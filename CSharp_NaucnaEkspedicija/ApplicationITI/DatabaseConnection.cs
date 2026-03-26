using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using Microsoft.Data.SqlClient;

namespace ApplicationITI
{
    public class DatabaseConnection
    {

        // LocalDB ne podrzava SQL logine pa se koristi
        // Windows autentifikacija za lokalni razvoj.
        // U produkciji bi se koristio AppITI SQL login.

        private readonly string _connectionString =
              @"Server=(localdb)\MSSQLLocalDB;Database=NaucnaEkspedicija;" +
              "Integrated Security=True;TrustServerCertificate=True;Pooling=False;";

        public SqlConnection GetOpenConnection()
        {
            var conn = new SqlConnection(_connectionString);
            conn.Open();

            // Активирамо Application Role одмах по отварању
            using var cmd = new SqlCommand("sp_setapprole", conn);
            cmd.CommandType = System.Data.CommandType.StoredProcedure;
            cmd.Parameters.AddWithValue("@rolename", "DataProviderITI");
            cmd.Parameters.AddWithValue("@password", "TerenskaSifra123");
            cmd.Parameters.AddWithValue("@fCreateCookie", false);
            cmd.ExecuteNonQuery();

            return conn;
        }
    }
}
        /*U razvojnom okruzenju (LocalDB) sve operacije
        se izvrsavaju pod Windows autentifikacijom.
        Aplikacione uloge DataProviderITI i DataProviderMN
        se aktiviraju odmah po konekciji kroz sp_setapprole
        i stvarno ogranicavaju pristup.
        Logini AppITI i AppMN, kao i useri Una, Milan i Tamara,
        demonstriraju bezbednosnu arhitekturu koja bi se
        koristila u produkcionom okruzenju sa pravоm
        SQL Server instancom.*/