using Microsoft.Data.SqlClient;
using System.Data;

namespace ApplicationMN.Services
{
    public static class StatistikaService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void PrikaziProjekte()
        {
            Console.WriteLine("\n=== Статистика пројеката ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.PROJEKTI_STATISTIKA", conn);
                var ds = new DataSet();
                da.Fill(ds, "Projekti");

                Console.WriteLine($"\n{"Пројекат",-35} {"Буџет",12} {"Потрошено",12} {"Преостало",12} {"% потрошње",12}");
                Console.WriteLine(new string('-', 85));

                foreach (DataRow row in ds.Tables["Projekti"].Rows)
                {
                    Console.WriteLine(
                        $"{row["Projekat"],-35} " +
                        $"{row["Budzet"],12:N2} " +
                        $"{row["Potroseno"],12:N2} " +
                        $"{row["PreostaloSredstava"],12:N2} " +
                        $"{row["ProcenatPotrosnje"],12:N2}");
                }
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziLokacije()
        {
            Console.WriteLine("\n=== Статистика локација ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.LOKACIJE_STATISTIKA", conn);
                var ds = new DataSet();
                da.Fill(ds, "Lokacije");

                Console.WriteLine($"\n{"ID",-5} {"Назив",-25} {"Тип",-20} {"Бр. узорака",12}");
                Console.WriteLine(new string('-', 65));

                foreach (DataRow row in ds.Tables["Lokacije"].Rows)
                {
                    Console.WriteLine(
                        $"{row["IdLokacija"],-5} " +
                        $"{row["Naziv"],-25} " +
                        $"{row["TipLokacije"],-20} " +
                        $"{row["UkupanBrojUzoraka"],12}");
                }
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziNaucnike()
        {
            Console.WriteLine("\n=== Научници на пројектима ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.TIMOVI_NA_PROJEKTIMA", conn);
                var ds = new DataSet();
                da.Fill(ds, "Timovi");

                Console.WriteLine($"\n{"Научник",-25} {"Титула",-15} {"Пројекат",-35} {"Улога",-20}");
                Console.WriteLine(new string('-', 95));

                foreach (DataRow row in ds.Tables["Timovi"].Rows)
                {
                    Console.WriteLine(
                        $"{row["Naucnik"],-25} " +
                        $"{row["Titula"],-15} " +
                        $"{row["Projekat"],-35} " +
                        $"{row["Uloga"],-20}");
                }
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziOpremu()
        {
            Console.WriteLine("\n=== Преглед опреме по пројектима ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.PREGLED_OPREME_PO_PROJEKTIMA", conn);
                var ds = new DataSet();
                da.Fill(ds, "Oprema");

                Console.WriteLine($"\n{"Логистичар",-25} {"Опрема",-30} {"Пројекат",-35}");
                Console.WriteLine(new string('-', 92));

                foreach (DataRow row in ds.Tables["Oprema"].Rows)
                {
                    Console.WriteLine(
                        $"{row["Logisticar"],-25} " +
                        $"{row["ZaduzenaOprema"],-30} " +
                        $"{row["Projekat"],-35}");
                }
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziTop3Uzorci()
        {
            Console.WriteLine("\n=== Топ 3 локације по узорцима ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.TOP3_LOKACIJE_UZORCI", conn);
                var ds = new DataSet();
                da.Fill(ds, "Top3");

                Console.WriteLine($"\n{"Локација",-30} {"Бр. узорака",12}");
                Console.WriteLine(new string('-', 44));

                foreach (DataRow row in ds.Tables["Top3"].Rows)
                    Console.WriteLine($"{row["Lokacija"],-30} {row["BrojUzoraka"],12}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziTop3Naucnici()
        {
            Console.WriteLine("\n=== Топ 3 локације по научницима ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.TOP3_LOKACIJE_NAUCNICI", conn);
                var ds = new DataSet();
                da.Fill(ds, "Top3");

                Console.WriteLine($"\n{"Локација",-30} {"Бр. научника",12}");
                Console.WriteLine(new string('-', 44));

                foreach (DataRow row in ds.Tables["Top3"].Rows)
                    Console.WriteLine($"{row["Lokacija"],-30} {row["BrojNaucnikaNaLokaciji"],12}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziTop3Troskovi()
        {
            Console.WriteLine("\n=== Топ 3 локације по трошковима ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.TOP3_LOKACIJE_TROSKOVI", conn);
                var ds = new DataSet();
                da.Fill(ds, "Top3");

                Console.WriteLine($"\n{"Локација",-30} {"Укупни трошкови",15}");
                Console.WriteLine(new string('-', 47));

                foreach (DataRow row in ds.Tables["Top3"].Rows)
                    Console.WriteLine($"{row["Lokacija"],-30} {row["UkupniTroskoviNaLokaciji"],15:N2}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziAngazovanja()
        {
            Console.WriteLine("\n=== Детаљи ангажовања по пројекту ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                var da = new SqlDataAdapter(
                    "SELECT * FROM api_mn.ANGAZOVANJE_DETALJI", conn);
                var ds = new DataSet();
                da.Fill(ds, "Angazovanja");

                Console.WriteLine($"\n{"Пројекат",-30} {"Члан",-20} {"Врста",-12} {"Улога",-20} {"Бр. узорака",12} {"Трошак",12}");
                Console.WriteLine(new string('-', 110));

                foreach (DataRow row in ds.Tables["Angazovanja"].Rows)
                {
                    Console.WriteLine(
                        $"{row["Projekat"],-30} " +
                        $"{row["ClanTima"],-20} " +
                        $"{row["Vrsta"],-12} " +
                        $"{row["Uloga"],-20} " +
                        $"{row["BrojUzoraka"],12} " +
                        $"{row["UkupanTrosak"],12:N2}");
                }
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void BrojAngazovanihClanova()
        {
            Console.WriteLine("\n=== Број ангажованих чланова на пројекту ===");

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz projekata
                Console.WriteLine("\nДоступни пројекти:");
                Console.WriteLine($"{"ID",-5} {"Назив",-35} {"Датум од",-12}");
                Console.WriteLine(new string('-', 54));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_mn.PREGLED_PROJEKATA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdProjekat"],-5} " +
                            $"{reader["Naziv"],-35} " +
                            $"{Convert.ToDateTime(reader["DatumOd"]):d}");

                Console.Write("\nID пројекта: ");
                if (!int.TryParse(Console.ReadLine(), out int idProjekat))
                {
                    Console.WriteLine("Неважећи ID пројекта.");
                    return;
                }

                using var cmdFn = new SqlCommand(
                    "SELECT api_mn.BrojAngazovanihClanova(@idProjekat)", conn);
                cmdFn.Parameters.AddWithValue("@idProjekat", idProjekat);
                var result = cmdFn.ExecuteScalar();

                if (result == null || result == DBNull.Value)
                    Console.WriteLine("На овом пројекту нема евидентираних ангажовања.");
                else
                    Console.WriteLine($"Број ангажованих чланова: {result}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
        public static void TestirajZabranjeniPristup()
        {
            Console.WriteLine("\n=== Тест безбедносног слоја ===");
            Console.WriteLine("Покушај приступа api_iti објекту из MN апликације...");

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand(
                    "SELECT TOP 1 * FROM api_iti.PREGLED_TERENA", conn);
                cmd.ExecuteReader();
                Console.WriteLine("ГРЕШКА — Приступ је дозвољен, а не сме бити!");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"OK — Приступ исправно одбијен: {ex.Message}");
            }
        }
    }
}