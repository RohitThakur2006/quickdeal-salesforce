@isTest
private class OrderTriggerTest {
    private static final String ACC_CODE = 'C001';
    private static final String PROD_LAPTOP_CODE = 'P001';
    private static final String PROD_MOUSE_CODE = 'P002';
    private static final String PROD_KEYBOARD_CODE = 'P003';

    @TestSetup
    static void makeData() {
        Account acc = new Account(
            Name = 'Apex Solutions',
            Customer_Code__c = ACC_CODE,
            Industry = 'IT Services',
            BillingCity = 'Chennai'
        );
        insert acc;

        List<Product__c> products = new List<Product__c>{
            new Product__c(
                Name = 'Laptop Pro 14',
                Product_Code__c = PROD_LAPTOP_CODE,
                Category__c = 'Computers',
                Unit_Price__c = 65000,
                Stock_Qty__c = 40,
                Active__c = true
            ),
            new Product__c(
                Name = 'Wireless Mouse',
                Product_Code__c = PROD_MOUSE_CODE,
                Category__c = 'Accessories',
                Unit_Price__c = 800,
                Stock_Qty__c = 200,
                Active__c = true
            ),
            new Product__c(
                Name = 'Mechanical Keyboard',
                Product_Code__c = PROD_KEYBOARD_CODE,
                Category__c = 'Accessories',
                Unit_Price__c = 3500,
                Stock_Qty__c = 120,
                Active__c = true
            )
        };
        insert products;

        Order__c sampleOrder = new Order__c(
            Order_Ref__c = 'TEST-SAMPLE-001',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 5
        );
        insert sampleOrder;

        List<Order_Item__c> sampleItems = new List<Order_Item__c>{
            new Order_Item__c(
                Order__c = sampleOrder.Id,
                Product__c = products[2].Id,
                Quantity__c = 10,
                Unit_Price__c = 3500
            ),
            new Order_Item__c(
                Order__c = sampleOrder.Id,
                Product__c = products[1].Id,
                Quantity__c = 10,
                Unit_Price__c = 800
            )
        };
        insert sampleItems;
    }

    @isTest
    static void shipOrder_reducesStock() {
        Order__c sampleOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Order_Ref__c = 'TEST-SAMPLE-001'
            LIMIT 1
        ];
        sampleOrder.Status__c = 'Submitted';
        update sampleOrder;

        Test.startTest();
        sampleOrder.Status__c = 'Shipped';
        Database.SaveResult result = Database.update(sampleOrder, false);
        Test.stopTest();

        Assert.isTrue(
            result.isSuccess(),
            'Shipping order with sufficient stock should succeed: ' +
            (result.isSuccess() ? '' : result.getErrors()[0].getMessage())
        );

        Map<String, Product__c> afterProducts = getProductsByCode();
        Assert.areEqual(
            110,
            afterProducts.get(PROD_KEYBOARD_CODE).Stock_Qty__c,
            'P003 stock should decrease from 120 to 110 after shipping 10 units'
        );
        Assert.areEqual(
            190,
            afterProducts.get(PROD_MOUSE_CODE).Stock_Qty__c,
            'P002 stock should decrease from 200 to 190 after shipping 10 units'
        );
    }

    @isTest
    static void shipOrder_insufficientStock_blocked() {
        Account acc = getTestAccount();
        Map<String, Product__c> productsByCode = getProductsByCode();
        Product__c laptop = productsByCode.get(PROD_LAPTOP_CODE);
        Product__c keyboard = productsByCode.get(PROD_KEYBOARD_CODE);

        Order__c ord = new Order__c(
            Order_Ref__c = 'TEST-INSUFF-001',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        insert ord;

        insert new List<Order_Item__c>{
            new Order_Item__c(
                Order__c = ord.Id,
                Product__c = keyboard.Id,
                Quantity__c = 3,
                Unit_Price__c = 3500
            ),
            new Order_Item__c(
                Order__c = ord.Id,
                Product__c = laptop.Id,
                Quantity__c = 50,
                Unit_Price__c = 65000
            )
        };
        ord.Status__c = 'Approved';
        update ord;

        Test.startTest();
        ord.Status__c = 'Shipped';
        Database.SaveResult result = Database.update(ord, false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Order lacking stock for Laptop Pro 14 must be blocked');
        Assert.isTrue(
            !result.getErrors().isEmpty() &&
            result.getErrors()[0].getMessage().contains(
                'Insufficient stock for Laptop Pro 14. Available: 40, Requested: 50'
            ),
            'Expected insufficient stock error message, got: ' +
            (result.getErrors().isEmpty() ? 'no errors' : result.getErrors()[0].getMessage())
        );

        Map<String, Product__c> afterProducts = getProductsByCode();
        Assert.areEqual(
            40,
            afterProducts.get(PROD_LAPTOP_CODE).Stock_Qty__c,
            'P001 stock must stay 40 when shipping is blocked'
        );
        Assert.areEqual(
            120,
            afterProducts.get(PROD_KEYBOARD_CODE).Stock_Qty__c,
            'P003 stock must stay 120 due to all-or-nothing per-order rollback (R6)'
        );
    }

    @isTest
    static void shipOrders_bulk200() {
        Account acc = getTestAccount();
        Product__c bulkProduct = new Product__c(
            Name = 'Bulk Test Accessory',
            Product_Code__c = 'P999',
            Category__c = 'Accessories',
            Unit_Price__c = 100,
            Stock_Qty__c = 1000,
            Active__c = true
        );
        insert bulkProduct;

        List<Order__c> bulkOrders = new List<Order__c>();
        for (Integer i = 0; i < 200; i++) {
            bulkOrders.add(new Order__c(
                Order_Ref__c = 'TEST-BULK-' + String.valueOf(i).leftPad(3, '0'),
                Account__c = acc.Id,
                Order_Date__c = Date.today(),
                Status__c = 'Draft',
                Discount_Percent__c = 0
            ));
        }
        insert bulkOrders;

        List<Order_Item__c> bulkItems = new List<Order_Item__c>();
        for (Order__c ord : bulkOrders) {
            bulkItems.add(new Order_Item__c(
                Order__c = ord.Id,
                Product__c = bulkProduct.Id,
                Quantity__c = 1,
                Unit_Price__c = 100
            ));
        }
        insert bulkItems;

        for (Order__c ord : bulkOrders) {
            ord.Status__c = 'Approved';
        }
        update bulkOrders;

        for (Order__c ord : bulkOrders) {
            ord.Status__c = 'Shipped';
        }

        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        Integer dmlBefore = Limits.getDmlStatements();
        Database.SaveResult[] results = Database.update(bulkOrders, false);
        Integer queriesUsed = Limits.getQueries() - queriesBefore;
        Integer dmlUsed = Limits.getDmlStatements() - dmlBefore;
        Test.stopTest();

        for (Integer i = 0; i < results.size(); i++) {
            Assert.isTrue(
                results[i].isSuccess(),
                'Bulk order at index ' + i + ' should ship cleanly: ' +
                (results[i].isSuccess() ? '' : results[i].getErrors()[0].getMessage())
            );
        }

        Assert.isTrue(
            queriesUsed <= 2,
            'Trigger handler must use at most 2 SOQL queries for 200 orders, used: ' + queriesUsed
        );
        Assert.isTrue(
            dmlUsed <= 2,
            'Batch update plus single handler DML must use at most 2 DML statements, used: ' + dmlUsed
        );

        Product__c afterBulkProd = [
            SELECT Stock_Qty__c
            FROM Product__c
            WHERE Id = :bulkProduct.Id
            LIMIT 1
        ];
        Assert.areEqual(
            800,
            afterBulkProd.Stock_Qty__c,
            'Shipping 200 orders of qty 1 should reduce stock from 1000 to 800'
        );
    }

    @isTest
    static void nonShipStatus_noStockChange() {
        Order__c sampleOrder = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Order_Ref__c = 'TEST-SAMPLE-001'
            LIMIT 1
        ];

        Test.startTest();
        sampleOrder.Status__c = 'Submitted';
        Database.SaveResult result = Database.update(sampleOrder, false);
        Test.stopTest();

        Assert.isTrue(
            result.isSuccess(),
            'Moving order from Draft to Submitted should succeed: ' +
            (result.isSuccess() ? '' : result.getErrors()[0].getMessage())
        );

        Map<String, Product__c> afterProducts = getProductsByCode();
        Assert.areEqual(
            120,
            afterProducts.get(PROD_KEYBOARD_CODE).Stock_Qty__c,
            'P003 stock must remain 120 when order moves from Draft to Submitted'
        );
        Assert.areEqual(
            200,
            afterProducts.get(PROD_MOUSE_CODE).Stock_Qty__c,
            'P002 stock must remain 200 when order moves from Draft to Submitted'
        );
        Assert.areEqual(
            40,
            afterProducts.get(PROD_LAPTOP_CODE).Stock_Qty__c,
            'P001 stock must remain 40 when order moves from Draft to Submitted'
        );
    }

    @isTest
    static void discountValidation_blocksAbove30() {
        Account acc = getTestAccount();
        Order__c invalidOrder = new Order__c(
            Order_Ref__c = 'TEST-DISC-35',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 35
        );

        Test.startTest();
        Database.SaveResult result = Database.insert(invalidOrder, false);
        Test.stopTest();

        Assert.isFalse(result.isSuccess(), 'Order with Discount_Percent__c = 35 must fail validation');
        Assert.isTrue(
            !result.getErrors().isEmpty() &&
            result.getErrors()[0].getMessage().contains('Discount must be between 0 and 30 percent.'),
            'Expected discount validation message, got: ' +
            (result.getErrors().isEmpty() ? 'no errors' : result.getErrors()[0].getMessage())
        );
    }

    @isTest
    static void shipOrders_partialSuccess_competingOrders() {
        Account acc = getTestAccount();
        Map<String, Product__c> productsByCode = getProductsByCode();
        Product__c laptop = productsByCode.get(PROD_LAPTOP_CODE);

        Order__c ordA = new Order__c(
            Order_Ref__c = 'TEST-COMP-A',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        Order__c ordB = new Order__c(
            Order_Ref__c = 'TEST-COMP-B',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        insert new List<Order__c>{ ordA, ordB };

        insert new List<Order_Item__c>{
            new Order_Item__c(
                Order__c = ordA.Id,
                Product__c = laptop.Id,
                Quantity__c = 25,
                Unit_Price__c = 65000
            ),
            new Order_Item__c(
                Order__c = ordB.Id,
                Product__c = laptop.Id,
                Quantity__c = 25,
                Unit_Price__c = 65000
            )
        };

        ordA.Status__c = 'Approved';
        ordB.Status__c = 'Approved';
        update new List<Order__c>{ ordA, ordB };

        ordA.Status__c = 'Shipped';
        ordB.Status__c = 'Shipped';

        Test.startTest();
        Database.SaveResult[] results = Database.update(new List<Order__c>{ ordA, ordB }, false);
        Test.stopTest();

        Assert.isTrue(results[0].isSuccess(), 'First competing order ORD-A (25 of 40) should save');
        Assert.isFalse(results[1].isSuccess(), 'Second competing order ORD-B (25 vs 15 left) should fail');
        Assert.isTrue(
            !results[1].getErrors().isEmpty() &&
            results[1].getErrors()[0].getMessage().contains(
                'Insufficient stock for Laptop Pro 14. Available: 15, Requested: 25'
            ),
            'Expected ORD-B error with remaining stock 15, got: ' +
            (results[1].getErrors().isEmpty() ? 'no errors' : results[1].getErrors()[0].getMessage())
        );

        Product__c afterLaptop = [SELECT Stock_Qty__c FROM Product__c WHERE Id = :laptop.Id LIMIT 1];
        Assert.areEqual(15, afterLaptop.Stock_Qty__c, 'P001 stock should be 15 after ORD-A ships');

        Map<Id, Order__c> afterOrders = new Map<Id, Order__c>([
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id IN :new Set<Id>{ ordA.Id, ordB.Id }
        ]);
        Assert.areEqual('Shipped', afterOrders.get(ordA.Id).Status__c, 'ORD-A should remain Shipped');
        Assert.areEqual('Approved', afterOrders.get(ordB.Id).Status__c, 'ORD-B should remain Approved');
    }

    @isTest
    static void orderSummaryAndHandlerEdgeCases() {
        Account acc = getTestAccount();
        Order__c sampleOrder = [
            SELECT Id, Name, Status__c
            FROM Order__c
            WHERE Order_Ref__c = 'TEST-SAMPLE-001'
            LIMIT 1
        ];

        OrderSummaryController.OrderSummaryWrapper summary = OrderSummaryController.getSummary(sampleOrder.Id);
        Assert.areEqual(sampleOrder.Name, summary.orderName, 'Summary orderName must match Order Name');
        Assert.areEqual(2, summary.itemCount, 'Summary itemCount must equal 2');
        Assert.areEqual(43000, summary.grossAmount, 'Summary grossAmount must equal 43000');
        Assert.areEqual(5, summary.discountPercent, 'Summary discountPercent must equal 5');
        Assert.areEqual(40850, summary.netAmount, 'Summary netAmount must equal 40850');
        Assert.areEqual('Standard', summary.priorityLabel, 'Summary priorityLabel must be Standard');
        Assert.areEqual(2, summary.items.size(), 'Summary items list must have 2 rows');
        Assert.areEqual('Mechanical Keyboard', summary.items[0].productName, 'Items should sort by Product Name ASC');
        Assert.areEqual(10, summary.items[0].quantity, 'First item quantity should be 10');
        Assert.areEqual(3500, summary.items[0].unitPrice, 'First item unitPrice should be 3500');
        Assert.areEqual(35000, summary.items[0].lineTotal, 'First item lineTotal should be 35000');

        Boolean nullThrew = false;
        try {
            OrderSummaryController.getSummary(null);
        } catch (AuraHandledException ex) {
            nullThrew = true;
        }
        Assert.isTrue(nullThrew, 'Null orderId must throw AuraHandledException');

        Boolean missingThrew = false;
        try {
            OrderSummaryController.getSummary(acc.Id);
        } catch (AuraHandledException ex) {
            missingThrew = true;
        }
        Assert.isTrue(missingThrew, 'Non-existent orderId must throw AuraHandledException');

        OrderTriggerHandler.handleShipped(null, null);
        OrderTriggerHandler.handleShipped(new List<Order__c>(), null);

        Order__c emptyOrder = new Order__c(
            Order_Ref__c = 'TEST-EMPTY-001',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0
        );
        insert emptyOrder;

        Product__c zeroStockProd = new Product__c(
            Name = 'Zero Stock Cable',
            Product_Code__c = 'P998',
            Category__c = 'Accessories',
            Unit_Price__c = 250,
            Stock_Qty__c = null,
            Active__c = true
        );
        insert zeroStockProd;

        Order__c zeroStockOrder = new Order__c(
            Order_Ref__c = 'TEST-ZERO-001',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0
        );
        insert zeroStockOrder;
        insert new Order_Item__c(
            Order__c = zeroStockOrder.Id,
            Product__c = zeroStockProd.Id,
            Quantity__c = 1,
            Unit_Price__c = 250
        );

        emptyOrder.Status__c = 'Submitted';
        sampleOrder.Status__c = 'Approved';
        zeroStockOrder.Status__c = 'Approved';
        update new List<Order__c>{ emptyOrder, sampleOrder, zeroStockOrder };

        Test.startTest();
        emptyOrder.Status__c = 'Shipped';
        Database.SaveResult emptyResult = Database.update(emptyOrder, false);

        // Cover handler's defensive 0-item guards directly (DML is blocked by Cannot_Ship_Empty_Order VR)
        OrderTriggerHandler.handleShipped(
            new List<Order__c>{ new Order__c(Id = emptyOrder.Id, Status__c = 'Shipped') },
            null
        );
        OrderTriggerHandler.handleShipped(
            new List<Order__c>{
                new Order__c(Id = emptyOrder.Id, Status__c = 'Shipped'),
                new Order__c(Id = zeroStockOrder.Id, Status__c = 'Shipped')
            },
            null
        );

        sampleOrder.Status__c = 'Shipped';
        update sampleOrder;
        sampleOrder.Bulk_Notes__c = 'Already shipped note';
        update sampleOrder;

        zeroStockOrder.Status__c = 'Shipped';
        Database.SaveResult zeroResult = Database.update(zeroStockOrder, false);
        Test.stopTest();

        Assert.isFalse(emptyResult.isSuccess(), '0-item shipped order must be blocked by Cannot_Ship_Empty_Order');
        Assert.isTrue(
            !emptyResult.getErrors().isEmpty() &&
            emptyResult.getErrors()[0].getMessage().contains('Cannot ship an order with no order items.'),
            'Expected Cannot_Ship_Empty_Order message, got: ' +
            (emptyResult.getErrors().isEmpty() ? 'no errors' : emptyResult.getErrors()[0].getMessage())
        );
        Assert.isFalse(zeroResult.isSuccess(), 'Null/zero-stock order should fail');
        Assert.isTrue(
            zeroResult.getErrors()[0].getMessage().contains(
                'Insufficient stock for Zero Stock Cable. Available: 0, Requested: 1'
            ),
            'Null Stock_Qty__c should format as Available: 0'
        );
    }

    @isTest
    static void validationGuards_accountHighValueAndDuplicateItem() {
        Account acc = getTestAccount();
        Map<String, Product__c> productsByCode = getProductsByCode();
        Product__c laptop = productsByCode.get(PROD_LAPTOP_CODE);
        Product__c keyboard = productsByCode.get(PROD_KEYBOARD_CODE);

        Order__c noAccountOrder = new Order__c(
            Order_Ref__c = 'TEST-NO-ACC',
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0
        );

        Order__c highValueUnapproved = new Order__c(
            Order_Ref__c = 'TEST-HV-GUARD',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0
        );
        insert highValueUnapproved;
        insert new Order_Item__c(
            Order__c = highValueUnapproved.Id,
            Product__c = laptop.Id,
            Quantity__c = 2,
            Unit_Price__c = 65000
        );

        Order__c sampleOrder = [
            SELECT Id
            FROM Order__c
            WHERE Order_Ref__c = 'TEST-SAMPLE-001'
            LIMIT 1
        ];
        Order_Item__c dupItem = new Order_Item__c(
            Order__c = sampleOrder.Id,
            Product__c = keyboard.Id,
            Quantity__c = 1,
            Unit_Price__c = 3500
        );

        Test.startTest();
        Database.SaveResult noAccRes = Database.insert(noAccountOrder, false);

        highValueUnapproved.Status__c = 'Approved';
        Database.SaveResult hvApproveRes = Database.update(highValueUnapproved, false);

        highValueUnapproved.Status__c = 'Shipped';
        Database.SaveResult hvShipRes = Database.update(highValueUnapproved, false);

        Database.SaveResult dupItemRes = Database.insert(dupItem, false);
        Test.stopTest();

        Assert.isFalse(noAccRes.isSuccess(), 'Order without Account__c must be blocked by Account_Required');
        Assert.isTrue(
            !noAccRes.getErrors().isEmpty() &&
            noAccRes.getErrors()[0].getMessage().contains('Account is required on an Order.'),
            'Expected Account_Required error message'
        );

        Assert.isFalse(hvApproveRes.isSuccess(), 'Manual Approved transition on unapproved High Value order must fail');
        Assert.isTrue(
            !hvApproveRes.getErrors().isEmpty() &&
            hvApproveRes.getErrors()[0].getMessage().contains('must complete approval'),
            'Expected High_Value_Requires_Approval message on Approved'
        );

        Assert.isFalse(hvShipRes.isSuccess(), 'Manual Shipped transition on unapproved High Value order must fail');
        String hvShipErrors = '';
        for (Database.Error err : hvShipRes.getErrors()) {
            hvShipErrors += err.getMessage() + ' | ';
        }
        Assert.isTrue(
            hvShipErrors.contains('must complete approval'),
            'Expected High_Value_Requires_Approval message on Shipped, got: ' + hvShipErrors
        );
        Assert.isTrue(
            hvShipErrors.contains('Draft orders must be Submitted or Approved before shipping.'),
            'Expected Cannot_Ship_Draft_Order message on Draft -> Shipped, got: ' + hvShipErrors
        );

        Assert.isFalse(dupItemRes.isSuccess(), 'Duplicate product on same order must be blocked by unique Order_Product_Key__c');
    }

    @isTest
    static void terminalStatusAndApprovalResetGuards() {
        Account acc = getTestAccount();
        Map<String, Product__c> productsByCode = getProductsByCode();
        Product__c laptop = productsByCode.get(PROD_LAPTOP_CODE);

        Order__c shippedOrd = new Order__c(
            Order_Ref__c = 'TEST-TERM-SHIP',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        Order__c approvedOrd = new Order__c(
            Order_Ref__c = 'TEST-RESET-APP',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        Order__c approvedItemOrd = new Order__c(
            Order_Ref__c = 'TEST-RESET-ITEM',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        Order__c approvedDiscOrd = new Order__c(
            Order_Ref__c = 'TEST-RESET-DISC',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0,
            Approval_Completed__c = true
        );
        Order__c smallApprovedOrd = new Order__c(
            Order_Ref__c = 'TEST-RESET-GROW',
            Account__c = acc.Id,
            Order_Date__c = Date.today(),
            Status__c = 'Draft',
            Discount_Percent__c = 0
        );
        insert new List<Order__c>{ shippedOrd, approvedOrd, approvedItemOrd, approvedDiscOrd, smallApprovedOrd };

        Product__c mouse = productsByCode.get(PROD_MOUSE_CODE);
        insert new List<Order_Item__c>{
            new Order_Item__c(Order__c = shippedOrd.Id, Product__c = laptop.Id, Quantity__c = 1, Unit_Price__c = 65000),
            new Order_Item__c(Order__c = approvedOrd.Id, Product__c = laptop.Id, Quantity__c = 2, Unit_Price__c = 65000),
            new Order_Item__c(Order__c = approvedItemOrd.Id, Product__c = laptop.Id, Quantity__c = 2, Unit_Price__c = 65000),
            new Order_Item__c(Order__c = approvedDiscOrd.Id, Product__c = laptop.Id, Quantity__c = 2, Unit_Price__c = 65000),
            new Order_Item__c(Order__c = smallApprovedOrd.Id, Product__c = laptop.Id, Quantity__c = 1, Unit_Price__c = 65000)
        };

        shippedOrd.Status__c = 'Approved';
        approvedOrd.Status__c = 'Approved';
        approvedItemOrd.Status__c = 'Approved';
        approvedDiscOrd.Status__c = 'Approved';
        smallApprovedOrd.Status__c = 'Approved';
        update new List<Order__c>{ shippedOrd, approvedOrd, approvedItemOrd, approvedDiscOrd, smallApprovedOrd };

        shippedOrd.Status__c = 'Shipped';
        update shippedOrd;

        Test.startTest();
        // 1. Shipped -> Draft must be blocked (prevents double stock deduction)
        shippedOrd.Status__c = 'Draft';
        Database.SaveResult shipToDraft = Database.update(shippedOrd, false);

        // 2. Shipped -> Cancelled must be blocked
        shippedOrd.Status__c = 'Cancelled';
        shippedOrd.Cancel_Reason__c = 'Attempt after ship';
        Database.SaveResult shipToCancel = Database.update(shippedOrd, false);

        // 3. Approved -> Draft must reset Approval_Completed__c to false, blocking re-approval/shipping
        approvedOrd.Status__c = 'Draft';
        update approvedOrd;
        Order__c reloaded = [SELECT Id, Status__c, Approval_Completed__c FROM Order__c WHERE Id = :approvedOrd.Id];
        reloaded.Status__c = 'Approved';
        Database.SaveResult reApprove = Database.update(reloaded, false);

        // 4. Adding an item to an already Approved High Value order resets Status to Draft & Approval_Completed to false
        insert new Order_Item__c(Order__c = approvedItemOrd.Id, Product__c = mouse.Id, Quantity__c = 1, Unit_Price__c = 800);
        Order__c reloadedItemOrd = [SELECT Id, Status__c, Approval_Completed__c FROM Order__c WHERE Id = :approvedItemOrd.Id];

        // 5. Changing Discount_Percent__c on an already Approved order resets Status to Draft & Approval_Completed to false
        approvedDiscOrd.Discount_Percent__c = 5;
        update approvedDiscOrd;
        Order__c reloadedDiscOrd = [SELECT Id, Status__c, Approval_Completed__c FROM Order__c WHERE Id = :approvedDiscOrd.Id];

        // 6. Growing a small Approved order (65k) past 100k resets Status to Draft & Approval_Completed to false
        insert new Order_Item__c(Order__c = smallApprovedOrd.Id, Product__c = mouse.Id, Quantity__c = 50, Unit_Price__c = 800);
        Order__c reloadedSmallOrd = [SELECT Id, Status__c, Approval_Completed__c, Net_Amount__c FROM Order__c WHERE Id = :smallApprovedOrd.Id];
        Test.stopTest();

        Assert.isFalse(shipToDraft.isSuccess(), 'Shipped -> Draft must be blocked');
        Assert.isTrue(
            shipToDraft.getErrors()[0].getMessage().contains('cannot change status'),
            'Expected terminal status error for Shipped -> Draft'
        );
        Assert.isFalse(shipToCancel.isSuccess(), 'Shipped -> Cancelled must be blocked');
        Assert.isTrue(
            shipToCancel.getErrors()[0].getMessage().contains('cannot change status'),
            'Expected terminal status error for Shipped -> Cancelled'
        );
        Assert.isFalse(reloaded.Approval_Completed__c, 'Approved -> Draft must clear Approval_Completed__c');
        Assert.isFalse(reApprove.isSuccess(), 'High-value order returning from Draft must require fresh approval');

        Assert.areEqual('Draft', reloadedItemOrd.Status__c, 'Adding item to Approved HV order must reset Status__c to Draft');
        Assert.isFalse(reloadedItemOrd.Approval_Completed__c, 'Adding item to Approved HV order must clear Approval_Completed__c');

        Assert.areEqual('Draft', reloadedDiscOrd.Status__c, 'Changing discount on Approved order must reset Status__c to Draft');
        Assert.isFalse(reloadedDiscOrd.Approval_Completed__c, 'Changing discount on Approved order must clear Approval_Completed__c');

        Assert.isTrue(reloadedSmallOrd.Net_Amount__c >= 100000, 'Small order should now be High Value (>= 100k)');
        Assert.areEqual('Draft', reloadedSmallOrd.Status__c, 'Growing small Approved order past 100k must reset Status__c to Draft');
        Assert.isFalse(reloadedSmallOrd.Approval_Completed__c, 'Growing small Approved order past 100k must keep Approval_Completed__c false');
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE Customer_Code__c = :ACC_CODE LIMIT 1];
    }

    private static Map<String, Product__c> getProductsByCode() {
        Map<String, Product__c> byCode = new Map<String, Product__c>();
        for (Product__c prod : [
            SELECT Id, Name, Product_Code__c, Stock_Qty__c
            FROM Product__c
        ]) {
            byCode.put(prod.Product_Code__c, prod);
        }
        return byCode;
    }
}