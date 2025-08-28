import { LightningElement, api, track } from 'lwc';

export default class SearchableDatatable extends LightningElement {
    @api searchValue = '';
    @api data = [];
    @api columns = [];

    @track selectedRows = [];

    handleSearchChange(event) {
        const searchTerm = event.target.value;
        this.dispatchEvent(new CustomEvent('searchchange', { detail: { value: searchTerm } }));
    }

    handleSearchClick() {
        this.dispatchEvent(new CustomEvent('search'));
    }

    handleRowSelection(event) {
        this.selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('rowselection', { detail: { selectedRows: this.selectedRows } }));
    }
}