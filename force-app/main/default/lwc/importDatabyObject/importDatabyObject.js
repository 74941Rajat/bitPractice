import { api, LightningElement, track } from 'lwc';
import loadCSVData from '@salesforce/apex/importdataByobject.loadCSVData';
import importData from '@salesforce/apex/importdataByobject.importData';
import deleteHierarchy from '@salesforce/apex/HierarchyDataDeleter.deleteHierarchy';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';
import { loadScript } from 'lightning/platformResourceLoader';

export default class ImportDatabyObject extends LightningElement {
    @api recordId;
    acceptedFormats = ['.csv'];
    @track ColumnHeader = [];
    @track fileData = [];
    @track isLoading = false;
    @track showConfirmModal = false;
    @track csvFileName = '';
    @track excelFileName = '';
    sheetJsInitialized = false;
    isImporting = false;

    connectedCallback() {
        if (this.sheetJsInitialized) return;

        loadScript(this, SHEETJS)
            .then(() => {
                this.sheetJsInitialized = true;
                console.log('SheetJS loaded successfully');
            })
            .catch(error => {
                console.error('SheetJS failed to load', error);
                this.showToast('Error', 'Failed to load Excel parser.', 'error');
            });
    }

    handleUploadFinished(event) {
        const file = event.detail.files[0];
        this.csvFileName = file.name;
        const contentDocumentId = file.documentId;
        this.readFile(contentDocumentId);
    }

    handleExcelFileChange(event) {
        const files = event.target.files;
        if (!files || files.length === 0) {
            this.showToast('Error', 'No Excel files selected.', 'error');
            this.excelFileName = '';
            return;
        }

        this.isLoading = true;
        this.excelFileName = Array.from(files).map(f => f.name).join(', ');
        const allData = [];

        const fileReaders = Array.from(files).map((file) => {
            return new Promise((resolve, reject) => {
                const reader = new FileReader();
                reader.onload = (e) => {
                    try {
                        const data = new Uint8Array(e.target.result);
                        const workbook = XLSX.read(data, { type: 'array' });
                        const sheetData = [];

                        workbook.SheetNames.forEach((sheetName) => {
                            const worksheet = workbook.Sheets[sheetName];
                            const jsonData = XLSX.utils.sheet_to_json(worksheet, { header: 1 });
                            if (jsonData.length > 0) {
                                jsonData[0].unshift('SheetName');
                                for (let i = 1; i < jsonData.length; i++) {
                                    jsonData[i].unshift(sheetName);
                                }
                                sheetData.push(...jsonData);
                            }
                        });

                        resolve(sheetData);
                    } catch (error) {
                        reject(error);
                    }
                };
                reader.onerror = () => reject(new Error('File read error'));
                reader.readAsArrayBuffer(file);
            });
        });

        Promise.all(fileReaders)
            .then(results => {
                results.forEach((data, index) => {
                    if (!data.length) return;
                    if (index === 0) {
                        allData.push(...data);
                    } else {
                        allData.push(...data.slice(1)); // Skip header after first
                    }
                });
                this.processExcelData(allData);
            })
            .catch(error => {
                console.error('Error reading Excel files:', error);
                this.showToast('Error', 'Failed to read one or more Excel files.', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    async readFile(contentDocumentId) {
        this.isLoading = true;
        try {
            const csvData = await loadCSVData({ documentId: contentDocumentId });
            const correctData = this.correctCSV(csvData);
            this.ColumnHeader = this.getCSVHeader(correctData);
            this.fileData = this.extractFileData(correctData);
        } catch (error) {
            console.error('Error reading CSV file:', error);
            this.showToast('Error', 'Failed to read CSV file.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    correctCSV(csvData) {
        return csvData.map(row => row.replaceAll('\r', ''));
    }

    getCSVHeader(correctData) {
        return correctData[0].split(',').map(header => ({
            label: header.trim(),
            value: header.trim()
        }));
    }

    extractFileData(correctData) {
        return correctData.slice(1).map((rowStr, i) => {
            const row = {};
            const rowValues = rowStr.split(',');
            this.ColumnHeader.forEach((header, index) => {
                row[header.label] = rowValues[index]?.trim();
            });
            row['index__c'] = i + 1;
            return row;
        });
    }

    processExcelData(data) {
        if (!data.length) {
            this.showToast('Error', 'Empty Excel file.', 'error');
            return;
        }

        this.ColumnHeader = data[0].map(header => ({
            label: header.trim(),
            value: header.trim()
        }));

        const dataRows = data.slice(1);

        this.fileData = dataRows.map((row, i) => {
            const rowObj = {};
            this.ColumnHeader.forEach((header, index) => {
                rowObj[header.label] = row[index] ? row[index].toString().trim() : '';
            });
            rowObj['SheetName'] = rowObj['SheetName'] || '';
            rowObj['index__c'] = i + 1;
            return rowObj;
        });
    }

    handleImportData() {
        if (this.isImporting || !this.fileData.length) {
            this.showToast('Warning', 'No data to import or already importing.', 'warning');
            return;
        }

        this.isImporting = true;

        const idMap = new Map();
        const duplicateDetails = [];
        const validRows = [];

        this.fileData.forEach((row, index) => {
            const id = row['Id']?.trim();
            const text = row['Text']?.trim();
            const sheet = row['SheetName']?.trim() || 'Unknown Sheet';
            const masterCode = row['MasterCode']?.trim() || 'Unknown Master Code';

            if (!id || !text || id.toLowerCase() === 'id' || text.toLowerCase() === 'text') {
                return;
            }

            const key = `${sheet}::${id}::${masterCode}`;
            if (idMap.has(key)) {
                duplicateDetails.push(`Sheet "${sheet}", Row ${index + 2}`);
            } else {
                idMap.set(key, index);
                validRows.push(row);
            }
        });

        if (!validRows.length) {
            this.showToast('Error', 'All rows are missing required fields (Id and Text).', 'error');
            this.isImporting = false;
            return;
        }

        if (duplicateDetails.length > 0) {
            this.showToast(
                'Error',
                `Duplicate Ids found:\n${duplicateDetails.join('\n')}`,
                'error',
                0,
                'sticky'
            );
            this.isImporting = false;
            return;
        }

        const finalSelected = validRows.map(pro => {
            const quantityValue = pro['Quantity']?.trim();
            const isNumeric = !isNaN(quantityValue) && quantityValue !== '';

            return {
                index__c: pro['index__c'],
                Id__c: pro['Id'],
                Text__c: pro['Text'],
                Sheet_Name__c: pro['SheetName'],
                Quantity__c: isNumeric ? Number(quantityValue) : null,
                Textual_Quantity__c: isNumeric ? null : quantityValue || null,
                Unit_of_Measure__c: pro['UOM'],
                Rate_Analysis__c: this.recordId
            };
        });

        console.log('finalSelected', finalSelected);

        this.isLoading = true;

        importData({ compositeList: finalSelected, parentBatchId: this.recordId })
            .then(() => {
                this.showToast('Success', 'Import data saved successfully', 'success');
            })
            .catch(error => {
                console.error(error);
                const message = error?.body?.message || 'Failed to import data.';
                this.showToast('Error', message, 'error');
                window.setTimeout(() => {
                    window.location.reload();
                }, 500);
            })
            .finally(() => {
                this.isLoading = false;
                this.isImporting = false;
            });
    }

    handleDeleteData() {
        this.showConfirmModal = true;
    }

    confirmDelete() {
        this.showConfirmModal = false;
        this.isLoading = true;

        deleteHierarchy({ rateAnalysisId: this.recordId })
            .then(() => {
                this.showToast('Success', 'Data deleted successfully.', 'success');
                window.setTimeout(() => {
                    window.location.reload();
                }, 500);
            })
            .catch(error => {
                console.error(error);
                const message = error?.body?.message || 'Failed to delete hierarchy.';
                this.showToast('Error', message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    cancelDelete() {
        this.showConfirmModal = false;
    }

    showToast(title, message, variant = 'info', duration = 5000, mode = 'dismissable') {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode,
                duration
            })
        );
    }
}