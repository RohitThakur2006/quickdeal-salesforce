import { LightningElement, api, wire } from 'lwc';
import getSummary from '@salesforce/apex/OrderSummaryController.getSummary';

const COLUMNS = [
    {
        label: 'Product',
        fieldName: 'productName',
        type: 'text',
        wrapText: true
    },
    {
        label: 'Qty',
        fieldName: 'quantity',
        type: 'number',
        initialWidth: 70,
        typeAttributes: {
            maximumFractionDigits: 0
        }
    },
    {
        label: 'Unit Price',
        fieldName: 'unitPrice',
        type: 'number',
        typeAttributes: {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }
    },
    {
        label: 'Line Total',
        fieldName: 'lineTotal',
        type: 'number',
        typeAttributes: {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }
    }
];

export default class OrderSummary extends LightningElement {
    @api recordId;

    columns = COLUMNS;
    summary;
    errorMessage;
    isLoading = true;

    @wire(getSummary, { orderId: '$recordId' })
    wiredSummary({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.summary = data;
            this.errorMessage = undefined;
        } else if (error) {
            this.summary = undefined;
            this.errorMessage = this.extractErrorMessage(error);
        }
    }

    get hasSummary() {
        return Boolean(this.summary);
    }

    get hasItems() {
        return Boolean(this.summary && this.summary.items && this.summary.items.length > 0);
    }

    get priorityLabel() {
        return this.summary && this.summary.priorityLabel ? this.summary.priorityLabel : 'Standard';
    }

    extractErrorMessage(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((item) => item.message).join(', ');
        }
        if (typeof error?.body?.message === 'string') {
            return error.body.message;
        }
        if (typeof error?.message === 'string') {
            return error.message;
        }
        return 'Unable to load order summary.';
    }
}