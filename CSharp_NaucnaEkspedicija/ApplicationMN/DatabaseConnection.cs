using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using Microsoft.Data.SqlClient;

namespace ApplicationMN
{
    public class DatabaseConnection
    {

        private readonly string _connectionString =
          @"Server=(localdb)\MSSQLLocalDB;Database=NaucnaEkspedicija;" +
          "Integrated Security=True;TrustServerCertificate=True;Pooling=False;";

        public SqlConnection GetOpenConnection()
        {
            var conn = new SqlConnection(_connectionString);
            conn.Open();


            using var cmd = new SqlCommand("sp_setapprole", conn);
            cmd.CommandType = System.Data.CommandType.StoredProcedure;
            cmd.Parameters.AddWithValue("@rolename", "DataProviderMN");  
            cmd.Parameters.AddWithValue("@password", "BudzetskaSifra456");
            cmd.Parameters.AddWithValue("@fCreateCookie", false);
            cmd.ExecuteNonQuery();

            return conn;
        }
    }
}
