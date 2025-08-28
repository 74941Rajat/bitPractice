public without sharing class RateAnalysisTreeController {

    // ----------------------------
    // Helper Methods
    // ----------------------------

    private static Integer compareExId(String a, String b) {
        List<Integer> aParts = parseExId(a);
        List<Integer> bParts = parseExId(b);
        Integer len = Math.max(aParts.size(), bParts.size());

        for (Integer i = 0; i < len; i++) {
            Integer aVal = i < aParts.size() ? aParts[i] : 0;
            Integer bVal = i < bParts.size() ? bParts[i] : 0;
            if (aVal != bVal) return aVal - bVal;
        }
        return 0;
    }

    private static List<Integer> parseExId(String input) {
        List<Integer> result = new List<Integer>();
        if (String.isBlank(input)) return result;
        for (String part : input.replaceAll('[^0-9.]', '').split('\\.')) {
            try {
                result.add(Integer.valueOf(part));
            } catch (Exception e) {
                result.add(0);
            }
        }
        return result;
    }

    private class CategoryComparator implements Comparator<Working_Category_TRN__c> {
        public Integer compare(Working_Category_TRN__c a, Working_Category_TRN__c b) {
            return compareExId(a.ExId__c, b.ExId__c);
        }
    }

    private class DescriptionComparator implements Comparator<Work_Description__c> {
        public Integer compare(Work_Description__c a, Work_Description__c b) {
            return compareExId(a.DExId__c, b.DExId__c);
        }
    }

    private class PackageComparator implements Comparator<Work_Package__c> {
        public Integer compare(Work_Package__c a, Work_Package__c b) {
            return compareExId(a.PExId__c, b.PExId__c);
        }
    }

    // ----------------------------
    // Method 1: Full Tree Data
    // ----------------------------

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getRateAnalysisTree(Id rateAnalysisId) {
        Map<String, Object> result = new Map<String, Object>();

        Rate_Analysis__c ra = [
            SELECT Id, Name,
                   (SELECT Opportunity_Tender__r.Name, Project__r.Name FROM Project_Rate_Analysis__r LIMIT 1)
            FROM Rate_Analysis__c
            WHERE Id = :rateAnalysisId
            LIMIT 1
        ];

        result.put('id', ra.Id);
        result.put('name', ra.Name);

        String tenderName = 'N/A';
        String projectName = 'N/A';

        if (!ra.Project_Rate_Analysis__r.isEmpty()) {
            Project_Rate_Analysis__c pra = ra.Project_Rate_Analysis__r[0];
            tenderName = pra.Opportunity_Tender__r != null ? pra.Opportunity_Tender__r.Name : 'N/A';
            projectName = pra.Project__r != null ? pra.Project__r.Name : 'N/A';
        }

        result.put('relatedTenderName', tenderName);
        result.put('relatedProjectName', projectName);

        Map<Id, List<Work_Item__c>> packageToItems = new Map<Id, List<Work_Item__c>>();
        Map<Id, List<Work_Item__c>> descriptionToItems = new Map<Id, List<Work_Item__c>>();

        List<Work_Item__c> items = [
            SELECT Id, Product__r.Name, Quantity__c, Rate__c, Sale_Rate__c, Type__c,
                   Work_Description__c, Work_Package__c,
                   Amount__c, Amount_of_Item_With_OHP__c
            FROM Work_Item__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ];

        for (Work_Item__c wi : items) {
            if (wi.Work_Package__c != null) {
                if (!packageToItems.containsKey(wi.Work_Package__c)) {
                    packageToItems.put(wi.Work_Package__c, new List<Work_Item__c>());
                }
                packageToItems.get(wi.Work_Package__c).add(wi);
            } else if (wi.Work_Description__c != null) {
                if (!descriptionToItems.containsKey(wi.Work_Description__c)) {
                    descriptionToItems.put(wi.Work_Description__c, new List<Work_Item__c>());
                }
                descriptionToItems.get(wi.Work_Description__c).add(wi);
            }
        }

        Map<String, List<Map<String, Object>>> sectionToCategories = new Map<String, List<Map<String, Object>>>();

        List<Working_Category_TRN__c> categories = [
            SELECT Id, Category_on_Tender__c, ExId__c, Section__c,
                   OH_Percentage__c, Profit_Percentage__c,
                   sum_of_description_Amt__c, Amt_with_OHP__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ];
        categories.sort(new CategoryComparator());

        Map<Id, List<Work_Description__c>> categoryToDescriptions = new Map<Id, List<Work_Description__c>>();
        for (Work_Description__c d : [
            SELECT Id, Work_Descriptions__c, DExId__c, Working_Category_TRN__c,
                   Quantity__c, UMO__c, Sum_of_Packages_Amt__c,
                   Amount_of_Package_with_OHP__c, Amount_of_Description_With_OHP_1__c, Amount_of_Description_Without_OHP_1__c
            FROM Work_Description__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ]) {
            if (!categoryToDescriptions.containsKey(d.Working_Category_TRN__c)) {
                categoryToDescriptions.put(d.Working_Category_TRN__c, new List<Work_Description__c>());
            }
            categoryToDescriptions.get(d.Working_Category_TRN__c).add(d);
        }

        Map<Id, List<Work_Package__c>> descriptionToPackages = new Map<Id, List<Work_Package__c>>();
        for (Work_Package__c p : [
            SELECT Id, Work_Package__c, PExId__c, Work_Description__c,
                   Quantity__c, UMO__c, Amount__c,
                   Final_Rate_Items_with_OHP__c, Pckg_Amount_with_OHP__c, Pckg_Amount_without_OHP__c
            FROM Work_Package__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ]) {
            if (!descriptionToPackages.containsKey(p.Work_Description__c)) {
                descriptionToPackages.put(p.Work_Description__c, new List<Work_Package__c>());
            }
            descriptionToPackages.get(p.Work_Description__c).add(p);
        }

        for (Working_Category_TRN__c cat : categories) {
            List<Map<String, Object>> descrList = new List<Map<String, Object>>();
            List<Work_Description__c> catDescs = categoryToDescriptions.get(cat.Id);

            if (catDescs != null) {
                catDescs.sort(new DescriptionComparator());
                for (Work_Description__c descr : catDescs) {
                    List<Map<String, Object>> pkgList = new List<Map<String, Object>>();
                    List<Work_Package__c> pkgs = descriptionToPackages.get(descr.Id);

                    if (pkgs != null && !pkgs.isEmpty()) {
                        pkgs.sort(new PackageComparator());
                        for (Work_Package__c pkg : pkgs) {
                            List<Map<String, Object>> prodList = new List<Map<String, Object>>();
                            if (packageToItems.containsKey(pkg.Id)) {
                                for (Work_Item__c item : packageToItems.get(pkg.Id)) {
                                    prodList.add(new Map<String, Object>{
                                        'id' => item.Id,
                                        'name' => item.Product__r?.Name,
                                        'quantity' => item.Quantity__c,
                                        'rate' => item.Rate__c,
                                        'saleRate' => item.Sale_Rate__c,
                                        'amount' => item.Amount__c,
                                        'amountWithOHP' => item.Amount_of_Item_With_OHP__c,
                                        'type' => item.Type__c
                                    });
                                }
                            }

                            pkgList.add(new Map<String, Object>{
                                'name' => pkg.Work_Package__c,
                                'PExId__c' => pkg.PExId__c,
                                'Quantity__c' => pkg.Quantity__c,
                                'UMO__c' => pkg.UMO__c,
                                'Amount__c' => pkg.Amount__c,
                                'Final_Rate_Items_with_OHP__c' => pkg.Final_Rate_Items_with_OHP__c,
                                'Pckg_Amount_with_OHP__c' => pkg.Pckg_Amount_with_OHP__c,
                                'Pckg_Amount_without_OHP__c' => pkg.Pckg_Amount_without_OHP__c,
                                'products' => prodList
                            });
                        }
                    }

                    if (descriptionToItems.containsKey(descr.Id)) {
                        List<Map<String, Object>> directProducts = new List<Map<String, Object>>();
                        for (Work_Item__c item : descriptionToItems.get(descr.Id)) {
                            directProducts.add(new Map<String, Object>{
                                'id' => item.Id,
                                'name' => item.Product__r?.Name,
                                'quantity' => item.Quantity__c,
                                'rate' => item.Rate__c,
                                'saleRate' => item.Sale_Rate__c,
                                'amount' => item.Amount__c,
                                'amountWithOHP' => item.Amount_of_Item_With_OHP__c,
                                'type' => item.Type__c
                            });
                        }

                        pkgList.add(new Map<String, Object>{
                            'name' => '',
                            'PExId__c' => '',
                            'products' => directProducts
                        });
                    }

                    descrList.add(new Map<String, Object>{
                        'name' => descr.Work_Descriptions__c,
                        'DExId__c' => descr.DExId__c,
                        'Quantity__c' => descr.Quantity__c,
                        'UMO__c' => descr.UMO__c,
                        'Sum_of_Packages_Amt__c' => descr.Sum_of_Packages_Amt__c,
                        'Amount_of_Package_with_OHP__c' => descr.Amount_of_Package_with_OHP__c,
                        'Amount_of_Description_With_OHP_1__c' => descr.Amount_of_Description_With_OHP_1__c,
                        'Amount_of_Description_Without_OHP_1__c' => descr.Amount_of_Description_Without_OHP_1__c,
                        'packages' => pkgList
                    });
                }
            }

            Map<String, Object> catMap = new Map<String, Object>{
                'name' => cat.Category_on_Tender__c,
                'ExId__c' => cat.ExId__c,
                'section' => cat.Section__c,
                'OH_Percentage__c' => cat.OH_Percentage__c,
                'Profit_Percentage__c' => cat.Profit_Percentage__c,
                'sum_of_description_Amt__c' => cat.sum_of_description_Amt__c,
                'Amt_with_OHP__c' => cat.Amt_with_OHP__c,
                'descriptions' => descrList
            };

            if (!sectionToCategories.containsKey(cat.Section__c)) {
                sectionToCategories.put(cat.Section__c, new List<Map<String, Object>>());
            }
            sectionToCategories.get(cat.Section__c).add(catMap);
        }

        result.put('sectionToCategories', sectionToCategories);
        return result;
    }




    // ----------------------------
    // Method 2: Flattened Three-Level Merged Hierarchy
    // ----------------------------

    @AuraEnabled(cacheable=true)
    public static Map<String, List<Map<String, Object>>> getThreeLevelHierarchy(Id rateAnalysisId) {
        Map<String, List<Map<String, Object>>> result = new Map<String, List<Map<String, Object>>>();

        List<Working_Category_TRN__c> categories = [
            SELECT Id, Category_on_Tender__c, ExId__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ];
        categories.sort(new CategoryComparator());

        Map<Id, List<Work_Description__c>> categoryToDescriptions = new Map<Id, List<Work_Description__c>>();
        for (Work_Description__c d : [
            SELECT Id, Work_Descriptions__c, DExId__c, Working_Category_TRN__c
            FROM Work_Description__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ]) {
            if (!categoryToDescriptions.containsKey(d.Working_Category_TRN__c)) {
                categoryToDescriptions.put(d.Working_Category_TRN__c, new List<Work_Description__c>());
            }
            categoryToDescriptions.get(d.Working_Category_TRN__c).add(d);
        }

        Map<Id, List<Work_Package__c>> descriptionToPackages = new Map<Id, List<Work_Package__c>>();
        for (Work_Package__c p : [
            SELECT Id, Work_Package__c, PExId__c, Work_Description__c
            FROM Work_Package__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ]) {
            if (!descriptionToPackages.containsKey(p.Work_Description__c)) {
                descriptionToPackages.put(p.Work_Description__c, new List<Work_Package__c>());
            }
            descriptionToPackages.get(p.Work_Description__c).add(p);
        }

        for (Working_Category_TRN__c cat : categories) {
            String catName = cat.Category_on_Tender__c;
            List<Map<String, Object>> rowList = new List<Map<String, Object>>();

            List<Work_Description__c> descs = categoryToDescriptions.get(cat.Id);
            if (descs != null && !descs.isEmpty()) {
                descs.sort(new DescriptionComparator());

                for (Work_Description__c descr : descs) {
                    List<Work_Package__c> pkgs = descriptionToPackages.get(descr.Id);
                    if (pkgs != null && !pkgs.isEmpty()) {
                        pkgs.sort(new PackageComparator());

                        for (Work_Package__c pkg : pkgs) {
                            rowList.add(new Map<String, Object>{
                                'category' => catName,
                                'categoryExId' => cat.ExId__c,
                                'description' => descr.Work_Descriptions__c,
                                'descriptionExId' => descr.DExId__c,
                                'package' => pkg.Work_Package__c,
                                'packageExId' => pkg.PExId__c
                            });
                        }
                    } else {
                        rowList.add(new Map<String, Object>{
                            'category' => catName,
                            'categoryExId' => cat.ExId__c,
                            'description' => descr.Work_Descriptions__c,
                            'descriptionExId' => descr.DExId__c,
                            'package' => '',
                            'packageExId' => ''
                        });
                    }
                }
            } else {
                rowList.add(new Map<String, Object>{
                    'category' => catName,
                    'categoryExId' => cat.ExId__c,
                    'description' => '',
                    'descriptionExId' => '',
                    'package' => '',
                    'packageExId' => ''
                });
            }

            result.put(catName, rowList);
        }

        return result;
    }
}