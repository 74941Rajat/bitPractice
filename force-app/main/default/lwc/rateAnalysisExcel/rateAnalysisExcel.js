import { LightningElement, api, track, wire } from 'lwc';
import getRateAnalysisTree from '@salesforce/apex/RateAnalysisTreeController.getRateAnalysisTree';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadScript } from 'lightning/platformResourceLoader';

import xlsxStyleLib from '@salesforce/resourceUrl/SheetJS';

import fileSaverLib from '@salesforce/resourceUrl/FileSaver';

export default class RateAnalysisExcel extends LightningElement {
    @api recordId;
    @track treeData;
    @track error;
    @track searchTerm = '';
    @track wiredResult;

    @track show3LevelView = false;
    @track threeLevelSections = [];

    xlsxInitialized = false;

    connectedCallback() {
    Promise.all([
        loadScript(this, xlsxStyleLib),
        loadScript(this, fileSaverLib)
    ])
    .then(() => {
        this.xlsxInitialized = true;
    })
    .catch(error => {
        this.showToast('Error loading XLSX libraries', error.message, 'error');
    });
}


    @wire(getRateAnalysisTree, { rateAnalysisId: '$recordId' })
    wiredRateAnalysis(result) {
        this.wiredResult = result;
        if (result.data) {
            this.treeData = this.processTreeData(result.data);
            this.buildThreeLevelData(result.data);
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.treeData = undefined;
            this.showToast('Error', this.error.body?.message || 'Error loading data', 'error');
        }
    }

    processTreeData(data) {
    if (!data) return null;

    const sectionToCategories = data.sectionToCategories || {};
    const categories = [];

    for (const section in sectionToCategories) {
        const catList = sectionToCategories[section];
        for (const cat of catList) {
            const catClone = {
                ...cat,
                section: section,
                exId: cat.exId || cat.ExId__c,
                ohPercent: cat.OH_Percentage__c,
                profitPercent: cat.Profit_Percentage__c,
                finalRateWithoutOHP: cat.sum_of_description_Amt__c,
                finalRateWithOHP: cat.Amt_with_OHP__c,
                _expanded: false,
                descriptions: (cat.descriptions || []).map(desc => ({
                    ...desc,
                    dExId: desc.dExId || desc.DExId__c,
                    quantity: desc.Quantity__c,
                    uom: desc.UMO__c,
                    descAmtWithOHP: desc.Amount_of_Description_With_OHP_1__c,
                    descAmtWithoutOHP: desc.Amount_of_Description_Without_OHP_1__c,
                    _expanded: false,
                    packages: (desc.packages || []).map(pkg => ({
                        ...pkg,
                        pExId: pkg.pExId || pkg.PExId__c,
                        quantity: pkg.Quantity__c,
                        uom: pkg.UMO__c,
                        pkgAmtWithOHP: pkg.Pckg_Amount_with_OHP__c,
                        pkgAmtWithoutOHP: pkg.Pckg_Amount_without_OHP__c,
                        finalRateWithOHP: pkg.Final_Rate_Items_with_OHP__c,
                        _expanded: false,
                        products: (pkg.products || []).map(prod => ({
                            ...prod,
                            type: prod.type || '',
                            amount: prod.amount?.toFixed(2),
                            rate: prod.rate?.toFixed(2),
                            saleRate: prod.saleRate?.toFixed(2)
                        }))
                    }))
                }))
            };
            categories.push(catClone);
        }
    }

    return {
        ...data,
        categories
    };
}


    toggle(event) {
    const { key, type, section } = event.currentTarget.dataset;

    const category = this.findCategoryInSection(section, key, type);
    if (!category) return;

    if (type === 'category') {
        category._expanded = !category._expanded;
    } else if (type === 'description') {
        const desc = category.descriptions.find(d =>
            d.name === key || d.dExId === key || d.DExId__c === key
        );
        if (desc) desc._expanded = !desc._expanded;
    } else if (type === 'package') {
        category.descriptions.forEach(desc => {
            const pkg = desc.packages.find(p =>
                p.name === key || p.pExId === key || p.PExId__c === key
            );
            if (pkg) pkg._expanded = !pkg._expanded;
        });
    }

    this.treeData = { ...this.treeData }; // force re-render
}


 findCategoryInSection(sectionName, key, type) {
    const section = this.treeData?.categories?.filter(c => c.section === sectionName);
    if (!section) return null;

    return section.find(cat =>
        type === 'category'
            ? cat.name === key || cat.exId === key || cat.ExId__c === key
            : cat.descriptions?.some(desc =>
                type === 'description'
                    ? desc.name === key || desc.dExId === key || desc.DExId__c === key
                    : desc.packages?.some(pkg =>
                        pkg.name === key || pkg.pExId === key || pkg.PExId__c === key
                    )
            )
    );
}
   


    findCategory(key, type) {
        return this.treeData?.categories?.find(cat =>
            type === 'category'
                ? cat.name === key || cat.exId === key || cat.ExId__c === key
                : cat.descriptions?.some(desc =>
                    type === 'description'
                        ? desc.name === key || desc.dExId === key || desc.DExId__c === key
                        : desc.packages?.some(pkg =>
                            pkg.name === key || pkg.pExId === key || pkg.PExId__c === key
                        )
                )
        );
    }

    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
    }

    get filteredTreeData() {
        if (!this.searchTerm || !this.treeData?.categories) return this.treeData;

        return {
            ...this.treeData,
            categories: this.treeData.categories
                .map(cat => this.filterCategory(cat))
                .filter(cat => cat.descriptions.length > 0)
        };
    }

    get sectionMap() {
        if (!this.filteredTreeData?.categories) return [];

        const map = {};

        this.filteredTreeData.categories.forEach(cat => {
            const section = cat.section || 'Unassigned';
            if (!map[section]) {
                map[section] = [];
            }
            map[section].push(cat);
        });

        return Object.keys(map).map(sectionName => ({
            section: sectionName,
            categories: map[sectionName]
        }));
    }

    filterCategory(category) {
        const filteredDescriptions = category.descriptions
            .map(desc => this.filterDescription(desc))
            .filter(desc => desc.packages.length > 0);

        return {
            ...category,
            _expanded: filteredDescriptions.length > 0,
            descriptions: filteredDescriptions
        };
    }

    filterDescription(description) {
        const filteredPackages = description.packages
            .map(pkg => this.filterPackage(pkg))
            .filter(pkg => pkg.products.length > 0);

        return {
            ...description,
            _expanded: filteredPackages.length > 0,
            packages: filteredPackages
        };
    }

    filterPackage(pkg) {
        const filteredProducts = pkg.products.filter(prod =>
            prod.name?.toLowerCase().includes(this.searchTerm)
        );

        return {
            ...pkg,
            _expanded: filteredProducts.length > 0,
            products: filteredProducts
        };
    }

    toggle3LevelView() {
        this.show3LevelView = !this.show3LevelView;
    }

    toggle3LevelSection(event) {
    const { sectionindex, catindex, descindex } = event.currentTarget.dataset;
    if (sectionindex !== undefined && catindex === undefined) {
        this.threeLevelSections[sectionindex]._expanded = !this.threeLevelSections[sectionindex]._expanded;
    } else if (catindex !== undefined && descindex === undefined) {
        this.threeLevelSections[sectionindex].categories[catindex]._expanded =
            !this.threeLevelSections[sectionindex].categories[catindex]._expanded;
    } else if (descindex !== undefined) {
        this.threeLevelSections[sectionindex].categories[catindex].descriptions[descindex]._expanded =
            !this.threeLevelSections[sectionindex].categories[catindex].descriptions[descindex]._expanded;
    }

    this.threeLevelSections = [...this.threeLevelSections]; // force rerender
}

    buildThreeLevelData(rawData) {
    this.threeLevelSections = [];

    if (!rawData?.sectionToCategories) return;

    for (const sectionName in rawData.sectionToCategories) {
        const categories = (rawData.sectionToCategories[sectionName] || []).map(cat => ({
            name: cat.name,
            exId: cat.exId || cat.ExId__c,
            _expanded: false,
            descriptions: (cat.descriptions || []).map(desc => ({
                name: desc.name,
                dExId: desc.dExId || desc.DExId__c,
                _expanded: false,
                packages: (desc.packages || []).map(pkg => ({
                    name: pkg.name,
                    pExId: pkg.pExId || pkg.PExId__c
                }))
            }))
        }));

        this.threeLevelSections.push({
            section: sectionName,
            _expanded: false,
            categories
        });
    }
}


    download3LevelExcel() {
    if (!this.xlsxInitialized || !this.treeData?.categories) {
        this.showToast('Please wait', 'Data or XLSX not ready', 'warning');
        return;
    }

    const workbook = XLSX.utils.book_new();

    // Group categories by section
    const sectionMap = {};
    this.treeData.categories.forEach(cat => {
        const section = cat.section || 'Unassigned';
        if (!sectionMap[section]) {
            sectionMap[section] = [];
        }
        sectionMap[section].push(cat);
    });

    for (const sectionName in sectionMap) {
        const rows = [['ExId', 'Category / Description / Package']];

        let previousPrefix = '';

        // Sorted categories by ExId
        const sortedCats = [...sectionMap[sectionName]].sort((a, b) => {
            const aKey = a.exId || '';
            const bKey = b.exId || '';
            return aKey.localeCompare(bKey, undefined, { numeric: true });
        });

        sortedCats.forEach(cat => {
            const currentPrefix = (cat.exId || '').split('.')[0];

            if (previousPrefix && currentPrefix !== previousPrefix) {
                rows.push(['', '']);  // Only one blank row when prefix changes
            }

            // Category row
            rows.push([cat.exId || '', cat.name || '']);

            (cat.descriptions || []).forEach(desc => {
                // Description row
                rows.push([desc.dExId || '', '   ' + (desc.name || '')]);

                (desc.packages || []).forEach(pkg => {
                    // Package row
                    rows.push([pkg.pExId || '', '      ' + (pkg.name || '')]);
                });
            });

            previousPrefix = currentPrefix;
        });

        const sheet = XLSX.utils.aoa_to_sheet(rows);

        // Styling header and bold ExId
        const range = XLSX.utils.decode_range(sheet['!ref']);
        for (let R = range.s.r; R <= range.e.r; ++R) {
            for (let C = 0; C < 2; ++C) {
                const cell = sheet[XLSX.utils.encode_cell({ r: R, c: C })];
                if (!cell) continue;

                if (R === 0) {
                    // Header style
                    cell.s = {
                        fill: { fgColor: { rgb: "FFFF00" } },
                        font: { bold: true }
                    };
                } else if (C === 0 && cell.v) {
                    // Bold ExId
                    cell.s = { font: { bold: true } };
                }
            }
        }

        const safeSheetName = sectionName.length > 31 ? sectionName.substring(0, 31) : sectionName;
        XLSX.utils.book_append_sheet(workbook, sheet, safeSheetName);
    }

    this.saveWorkbook(workbook, 'ThreeLevelRateAnalysis.xlsx');
}



  downloadExcel() {
    if (!this.xlsxInitialized || !this.treeData?.categories) {
        this.showToast('Please wait', 'Excel library is still loading or no data', 'warning');
        return;
    }

    const workbook = XLSX.utils.book_new();

    const sectionMap = {};
    this.treeData.categories.forEach(cat => {
        const section = cat.section || 'Unassigned';
        if (!sectionMap[section]) sectionMap[section] = [];
        sectionMap[section].push(cat);
    });

    for (const sectionName in sectionMap) {
        const rows = [[
            'ExId',
            'Category / Description / Package',
             'Constant',
            'UOM',
            'Type',
            'Product',
            'Constant',
            'Base Rate',
            'Tender Rate',
            'Final Rate without OHP',
            'Final Rate with OHP',
            '', // Blank column for visual separation
           
            'Final Rate Without OHP',
            'Final Rate With OHP',
            'Amount With OHP',
            'Amount Without OHP'
        ]];

        let prevPrefix = '';
        const sortedCats = [...sectionMap[sectionName]].sort((a, b) =>
            (a.exId || '').localeCompare(b.exId || '', undefined, { numeric: true })
        );

        sortedCats.forEach(cat => {
            const prefix = (cat.exId || '').split('.')[0];
            if (prevPrefix && prefix !== prevPrefix) {
                rows.push(['', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '']);
            }

            rows.push([
                cat.exId || '',
                cat.name || '',
                '', '', '', '', '', '', '',
                '', // gap
                '', '', // Constant/UOM empty for category
            
                cat.finalRateWithoutOHP || '',
                cat.finalRateWithOHP || '',
                '', '' // Amounts not at category level
            ]);

            (cat.descriptions || []).forEach(desc => {
                rows.push([
                    desc.dExId || '',
                    '   ' + desc.name || '',
                     desc.quantity || '',
                    desc.uom || '',
                    '', '', '', '', '', '', '',
                    '', // gap
                   
                    '', '',
                    desc.descAmtWithOHP || '',
                    desc.descAmtWithoutOHP || ''
                ]);

                (desc.packages || []).forEach(pkg => {
                    rows.push([
                        pkg.pExId || '',
                        '      ' + pkg.name || '',
                          pkg.quantity || '',
                        pkg.uom || '',
                        '', '', '', '', '', '', '',
                        '', // gap
                      
                        '', '',
                        pkg.pkgAmtWithOHP || '',
                        pkg.pkgAmtWithoutOHP || ''
                    ]);

                    const products = pkg.products || [];
                    products.forEach(prod => {
                        rows.push([
                            '', '', '', '',
                            prod.type || '',
                            prod.name || '',
                            prod.quantity || '',
                            prod.rate || '',
                            prod.saleRate || '',
                            prod.amount || '',
                            prod.amountWithOHP || '',
                            '', // gap
                            '', '', '', '', '', '', '', ''
                        ]);
                    });
                });
            });

            prevPrefix = prefix;
        });

        const sheet = XLSX.utils.aoa_to_sheet(rows);

        // Column widths
        sheet['!cols'] = [
            { wch: 10 },  // ExId
            { wch: 40 },  // Label
              { wch: 12 },  // Constant (new)
            { wch: 12 },  // UOM
            { wch: 12 },  // Type
            { wch: 25 },  // Product
            { wch: 12 },  // Constant
            { wch: 15 },  // Rate
            { wch: 15 },  // Sale Rate
            { wch: 20 },  // Final w/o OHP
            { wch: 20 },  // Final w/ OHP
            { wch: 2 },   // Spacer
          
            { wch: 20 },  // Final Rate W/O OHP
            { wch: 20 },  // Final Rate W/ OHP
            { wch: 20 },  // Amt With OHP
            { wch: 20 }   // Amt Without OHP
        ];

        // Styling
        const range = XLSX.utils.decode_range(sheet['!ref']);
        for (let R = range.s.r; R <= range.e.r; ++R) {
            for (let C = 0; C <= 17; ++C) {
                const addr = XLSX.utils.encode_cell({ r: R, c: C });
                const cell = sheet[addr];
                if (!cell) continue;
                if (!cell.s) cell.s = {};

                cell.s.border = {
                    top: { style: 'thin', color: { rgb: '000000' } },
                    bottom: { style: 'thin', color: { rgb: '000000' } },
                    left: { style: 'thin', color: { rgb: '000000' } },
                    right: { style: 'thin', color: { rgb: '000000' } }
                };

                if (R === 0) {
                    cell.s.fill = { fgColor: { rgb: "FDE9D9" } }; // Light peach
                    cell.s.font = { bold: true };
                    cell.s.alignment = { horizontal: "center", vertical: "middle" };
                }

                if (C === 0 || C === 1) {
                    cell.s.font = { ...cell.s.font, bold: true };
                    cell.s.alignment = { horizontal: "left", wrapText: true };
                }

                if ([5, 6, 7, 8, 15, 16, 17].includes(C) && cell.v) {
                    cell.s.numFmt = '"₹"#,##0.00';
                    cell.s.font = { ...cell.s.font, color: { rgb: "008000" } }; // Green
                }
            }
        }

        const safeSheetName = sectionName.length > 31 ? sectionName.substring(0, 31) : sectionName;
        XLSX.utils.book_append_sheet(workbook, sheet, safeSheetName);
    }

    this.saveWorkbook(workbook, 'RateAnalysisReport.xlsx');
}



downloadPdf() {
    if (!this.recordId) {
        this.showToast('Missing Record Id', 'Cannot generate PDF without a record ID.', 'error');
        return;
    }

    window.open(`/apex/RateAnalysisPdfExport?id=${this.recordId}`, '_blank');
}


    saveWorkbook(workbook, fileName) {
        const wbout = XLSX.write(workbook, { bookType: 'xlsx', type: 'binary' });
        const s2ab = s => {
            const buf = new ArrayBuffer(s.length);
            const view = new Uint8Array(buf);
            for (let i = 0; i < s.length; i++) {
                view[i] = s.charCodeAt(i) & 0xFF;
            }
            return buf;
        };

        const blob = new Blob([s2ab(wbout)], { type: 'application/octet-stream' });
        saveAs(blob, fileName);
    }

    get totalAmount() {
        if (!this.treeData?.categories) return '0.00';
        let total = 0;
        this.treeData.categories.forEach(cat => {
            cat.descriptions?.forEach(desc => {
                desc.packages?.forEach(pkg => {
                    pkg.products?.forEach(prod => {
                        total += parseFloat(prod.amount) || 0;
                    });
                });
            });
        });
        return total.toFixed(2);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}