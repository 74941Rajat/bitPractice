public class RateAnalysisWrappers {
    
    public class ProductWrapper {
        public String name { get; set; }
        public Decimal quantity { get; set; }
        public Decimal rate { get; set; }
        public Decimal saleRate { get; set; }
        public Decimal amount { get; set; }              // Final Rate Without OHP
        public Decimal amountWithOHP { get; set; }       // ✅ Final Rate With OHP
        public String type { get; set; }
    }

    public class PackageWrapper {
        public String name { get; set; }
        public String pExId { get; set; }
        public List<ProductWrapper> products { get; set; }
    }

    public class DescriptionWrapper {
        public String name { get; set; }
        public String dExId { get; set; }
        public List<PackageWrapper> packages { get; set; }
    }

    public class CategoryWrapper {
        public String name { get; set; }
        public String exId { get; set; }
        public String section { get; set; }
        public List<DescriptionWrapper> descriptions { get; set; }
    }
}