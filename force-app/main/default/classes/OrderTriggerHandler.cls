/**
 * Trigger handler for Order__c stock deduction on transition to Shipped.
 * Uses `without sharing` so non-admin users (e.g., Sales Rep / Sales Manager with
 * Read-only access to Product__c via Order_Entry) can still trigger atomic stock
 * updates on Product__c.Stock_Qty__c when shipping an order.
 */
public without sharing class OrderTriggerHandler {
    /**
     * Deducts Product__c.Stock_Qty__c for orders transitioning into 'Shipped'.
     * Bulkified to at most 2 SOQL queries and 1 DML update per batch.
     * Validates all items of each order atomically via a per-order tentative stock map
     * so failed orders never partially deduct stock.
     */
    public static void handleShipped(List<Order__c> newList, Map<Id, Order__c> oldMap) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        List<Order__c> shippedOrders = new List<Order__c>();
        Set<Id> shippedOrderIds = new Set<Id>();
        for (Order__c ord : newList) {
            Order__c oldOrd = (oldMap != null) ? oldMap.get(ord.Id) : null;
            if (ord.Id != null && ord.Status__c == 'Shipped' && (oldOrd == null || oldOrd.Status__c != 'Shipped')) {
                shippedOrders.add(ord);
                shippedOrderIds.add(ord.Id);
            }
        }

        if (shippedOrders.isEmpty()) {
            return;
        }

        // SOQL 1: Fetch all Order_Item__c rows for orders transitioning to Shipped
        List<Order_Item__c> allItems = [
            SELECT Id, Order__c, Product__c, Quantity__c
            FROM Order_Item__c
            WHERE Order__c IN :shippedOrderIds
            ORDER BY Order__c ASC, CreatedDate ASC, Id ASC
        ];

        // Guard 0-item shipped orders cleanly (skip Product SOQL and DML)
        if (allItems.isEmpty()) {
            return;
        }

        Map<Id, List<Order_Item__c>> itemsByOrderId = new Map<Id, List<Order_Item__c>>();
        Set<Id> productIds = new Set<Id>();
        for (Order_Item__c item : allItems) {
            if (item.Product__c != null) {
                productIds.add(item.Product__c);
            }
            if (!itemsByOrderId.containsKey(item.Order__c)) {
                itemsByOrderId.put(item.Order__c, new List<Order_Item__c>());
            }
            itemsByOrderId.get(item.Order__c).add(item);
        }

        if (productIds.isEmpty()) {
            return;
        }

        // SOQL 2: Fetch Product__c current stock once for the entire batch (locked FOR UPDATE)
        Map<Id, Product__c> productMap = new Map<Id, Product__c>([
            SELECT Id, Name, Stock_Qty__c
            FROM Product__c
            WHERE Id IN :productIds
            FOR UPDATE
        ]);

        Map<Id, Decimal> runningStock = new Map<Id, Decimal>();
        for (Id prodId : productMap.keySet()) {
            Decimal currentQty = productMap.get(prodId).Stock_Qty__c;
            runningStock.put(prodId, currentQty == null ? 0 : currentQty);
        }

        Set<Id> dirtyProductIds = new Set<Id>();

        // Process orders in trigger order with per-order all-or-nothing validation
        for (Order__c ord : shippedOrders) {
            List<Order_Item__c> orderItems = itemsByOrderId.get(ord.Id);
            if (orderItems == null || orderItems.isEmpty()) {
                continue;
            }

            try {
                Map<Id, Decimal> tentativeStock = new Map<Id, Decimal>();

                for (Order_Item__c item : orderItems) {
                    if (item.Product__c == null || !productMap.containsKey(item.Product__c)) {
                        continue;
                    }
                    Id prodId = item.Product__c;
                    Decimal available = tentativeStock.containsKey(prodId)
                        ? tentativeStock.get(prodId)
                        : (runningStock.containsKey(prodId) ? runningStock.get(prodId) : 0);
                    Decimal requested = (item.Quantity__c == null) ? 0 : item.Quantity__c;

                    if (available < requested) {
                        Product__c prod = productMap.get(prodId);
                        String message = 'Insufficient stock for ' + prod.Name
                            + '. Available: ' + formatQuantity(available)
                            + ', Requested: ' + formatQuantity(requested);
                        throw new InsufficientStockException(message);
                    }

                    tentativeStock.put(prodId, available - requested);
                }

                // Commit tentative deductions only after every item in the order succeeds
                for (Id prodId : tentativeStock.keySet()) {
                    runningStock.put(prodId, tentativeStock.get(prodId));
                    dirtyProductIds.add(prodId);
                }
            } catch (InsufficientStockException ex) {
                ord.addError(ex.getMessage());
                System.debug(LoggingLevel.ERROR, ex.getMessage());
            }
        }

        // DML 1: Persist updated stock once for all validated orders
        if (!dirtyProductIds.isEmpty()) {
            List<Product__c> productsToUpdate = new List<Product__c>();
            for (Id prodId : dirtyProductIds) {
                productsToUpdate.add(new Product__c(
                    Id = prodId,
                    Stock_Qty__c = runningStock.get(prodId)
                ));
            }
            update productsToUpdate;
        }
    }

    private static String formatQuantity(Decimal qty) {
        if (qty == null || qty == 0) {
            return '0';
        }
        return qty.stripTrailingZeros().toPlainString();
    }
}