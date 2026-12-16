public with sharing class OrderSummaryController {
    public class OrderSummaryWrapper {
        @AuraEnabled public String orderName { get; set; }
        @AuraEnabled public Integer itemCount { get; set; }
        @AuraEnabled public Decimal grossAmount { get; set; }
        @AuraEnabled public Decimal discountPercent { get; set; }
        @AuraEnabled public Decimal netAmount { get; set; }
        @AuraEnabled public String priorityLabel { get; set; }
        @AuraEnabled public List<OrderItemWrapper> items { get; set; }

        public OrderSummaryWrapper() {
            this.items = new List<OrderItemWrapper>();
        }
    }

    public class OrderItemWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String productName { get; set; }
        @AuraEnabled public Decimal quantity { get; set; }
        @AuraEnabled public Decimal unitPrice { get; set; }
        @AuraEnabled public Decimal lineTotal { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static OrderSummaryWrapper getSummary(Id orderId) {
        if (orderId == null) {
            throw createAuraException('Order ID is required.');
        }

        List<Order__c> orders = [
            SELECT Id, Name, Item_Count__c, Total_Amount__c, Discount_Percent__c, Net_Amount__c, Priority_Label__c
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        if (orders.isEmpty()) {
            throw createAuraException('Order not found.');
        }

        Order__c ord = orders[0];
        OrderSummaryWrapper summary = new OrderSummaryWrapper();
        summary.orderName = ord.Name;
        summary.itemCount = ord.Item_Count__c != null ? ord.Item_Count__c.intValue() : 0;
        summary.grossAmount = ord.Total_Amount__c != null ? ord.Total_Amount__c : 0;
        summary.discountPercent = ord.Discount_Percent__c != null ? ord.Discount_Percent__c : 0;
        summary.netAmount = ord.Net_Amount__c != null ? ord.Net_Amount__c : 0;
        summary.priorityLabel = ord.Priority_Label__c;

        List<Order_Item__c> orderItems = [
            SELECT Id, Product__r.Name, Quantity__c, Unit_Price__c, Line_Total__c
            FROM Order_Item__c
            WHERE Order__c = :orderId
            ORDER BY Product__r.Name ASC, Name ASC
        ];

        for (Order_Item__c item : orderItems) {
            OrderItemWrapper itemDto = new OrderItemWrapper();
            itemDto.id = item.Id;
            itemDto.productName = item.Product__r != null ? item.Product__r.Name : null;
            itemDto.quantity = item.Quantity__c != null ? item.Quantity__c : 0;
            itemDto.unitPrice = item.Unit_Price__c != null ? item.Unit_Price__c : 0;
            itemDto.lineTotal = item.Line_Total__c != null ? item.Line_Total__c : 0;
            summary.items.add(itemDto);
        }

        return summary;
    }

    private static AuraHandledException createAuraException(String message) {
        AuraHandledException ex = new AuraHandledException(message);
        ex.setMessage(message);
        return ex;
    }
}