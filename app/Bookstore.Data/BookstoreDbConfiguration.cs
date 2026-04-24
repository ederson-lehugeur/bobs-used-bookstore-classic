using System.Data.Entity;
using System.Data.Entity.SqlServer;

namespace Bookstore.Data
{
    public class BookstoreDbConfiguration : DbConfiguration
    {
        public BookstoreDbConfiguration()
        {
            SetProviderServices("System.Data.SqlClient", SqlProviderServices.Instance);
        }
    }
}
