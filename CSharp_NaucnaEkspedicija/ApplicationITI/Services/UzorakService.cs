using Microsoft.Data.SqlClient;
using System.Data;
using System.Text.Json;

namespace ApplicationITI.Services
{
    public static class UzorakService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void UbaciUzorak()
        {
            Console.WriteLine("\n=== Унос новог узорка ===");

            // Tip uzorka — numerički izbor da bi se izbegao problem sa ćirilicom
            Console.WriteLine("Тип узорка:");
            Console.WriteLine("  1. Вода");
            Console.WriteLine("  2. Земљиште");
            Console.WriteLine("  3. Ваздух");
            Console.WriteLine("  4. Биљни материјал");
            Console.WriteLine("  5. Минерал");
            Console.Write("Избор (1-5): ");

            var tipUzorka = Console.ReadLine() switch
            {
                "1" => "Вода",
                "2" => "Земљиште",
                "3" => "Ваздух",
                "4" => "Биљни материјал",
                "5" => "Минерал",
                _ => null
            };

            if (tipUzorka == null)
            {
                Console.WriteLine("Неважећи избор.");
                return;
            }

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz lokacija iz api_iti.PREGLED_LOKACIJA
                Console.WriteLine("\nДоступне локације:");
                Console.WriteLine($"{"ID",-5} {"Назив",-25} {"Тип",-20}");
                Console.WriteLine(new string('-', 52));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_LOKACIJA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdLokacija"],-5} " +
                            $"{reader["Naziv"],-25} " +
                            $"{reader["TipLokacije"],-20}");

                Console.Write("ID локације: ");
                if (!int.TryParse(Console.ReadLine(), out int idLokacija))
                {
                    Console.WriteLine("Неважећи ID локације.");
                    return;
                }

                // Prikaz projekata iz api_iti.PREGLED_PROJEKATA
                Console.WriteLine("\nДоступни пројекти:");
                Console.WriteLine($"{"ID",-5} {"Назив",-35} {"Датум од",-12}");
                Console.WriteLine(new string('-', 54));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_PROJEKATA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdProjekat"],-5} " +
                            $"{reader["Naziv"],-35} " +
                            $"{Convert.ToDateTime(reader["DatumOd"]):d}");

                Console.Write("ID пројекта: ");
                if (!int.TryParse(Console.ReadLine(), out int idProjekat))
                {
                    Console.WriteLine("Неважећи ID пројекта.");
                    return;
                }

                // Prikaz članova iz api_iti.PREGLED_CLANOVA
                Console.WriteLine("\nДоступни чланови тима:");
                Console.WriteLine($"{"ID",-5} {"Ime и презиме",-25} {"Врста",-12}");
                Console.WriteLine(new string('-', 44));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_CLANOVA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdClan"],-5} " +
                            $"{reader["ImePrezime"],-25} " +
                            $"{reader["Vrsta"],-12}");

                Console.Write("ID члана тима: ");
                if (!int.TryParse(Console.ReadLine(), out int idClan))
                {
                    Console.WriteLine("Неважећи ID члана.");
                    return;
                }

                // Unos uzorka kroz api_iti.UbaciUzorak
                using var cmdInsert = new SqlCommand("api_iti.UbaciUzorak", conn);
                cmdInsert.CommandType = CommandType.StoredProcedure;
                cmdInsert.Parameters.AddWithValue("@tipUzorka", tipUzorka);
                cmdInsert.Parameters.AddWithValue("@idLokacija", idLokacija);
                cmdInsert.Parameters.AddWithValue("@idProjekat", idProjekat);
                cmdInsert.Parameters.AddWithValue("@idClan", idClan);
                cmdInsert.ExecuteNonQuery();

                Console.WriteLine("\nУзорак је успешно евидентиран.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
        public static void DajUzorakKaoJSON()
        {
            Console.WriteLine("\n=== Узорак као JSON ===");

            Console.Write("ID узорка: ");
            if (!int.TryParse(Console.ReadLine(), out int idUzorak))
            {
                Console.WriteLine("Неважећи ID узорка.");
                return;
            }

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand("api_iti.DajUzorakKaoJSON", conn);
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.Parameters.AddWithValue("@idUzorak", idUzorak);

                var result = cmd.ExecuteScalar();
                if (result == null || result == DBNull.Value)
                {
                    Console.WriteLine($"Узорак са ID {idUzorak} не постоји у систему.");
                    return;
                }
                Console.WriteLine("\n" + result);
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziTeren()
        {
            Console.WriteLine("\n=== Преглед терена са GPS координатама ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand("api_iti.DajPregledTerenaKaoJSON", conn);
                cmd.CommandType = CommandType.StoredProcedure;

                var result = cmd.ExecuteScalar();

                if (result == null || result == DBNull.Value)
                {
                    Console.WriteLine("Нема података о терену.");
                    return;
                }

                Console.WriteLine("\n" + FormatJson(result.ToString()!));
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void PrikaziKriticneUzorke()
        {
            Console.WriteLine("\n=== Критични узорци — аларм ===");

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand("api_iti.DajKriticneUzorkeKaoJSON", conn);
                cmd.CommandType = CommandType.StoredProcedure;

                var result = cmd.ExecuteScalar();

                if (result == null || result == DBNull.Value)
                {
                    Console.WriteLine("Нема критичних узорака.");
                    return;
                }

                Console.WriteLine("\n" + FormatJson(result.ToString()!));
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
        public static void BrojUzorakaLokacije()
        {
            Console.WriteLine("\n=== Број узорака на локацији ===");

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz lokacija
                Console.WriteLine("\nДоступне локације:");
                Console.WriteLine($"{"ID",-5} {"Назив",-25} {"Тип",-20}");
                Console.WriteLine(new string('-', 52));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_LOKACIJA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdLokacija"],-5} " +
                            $"{reader["Naziv"],-25} " +
                            $"{reader["TipLokacije"],-20}");

                Console.Write("\nID локације: ");
                if (!int.TryParse(Console.ReadLine(), out int idLokacija))
                {
                    Console.WriteLine("Неважећи ID локације.");
                    return;
                }

                using var cmdFn = new SqlCommand(
                    "SELECT api_iti.BrojUzorakaLokacije(@idLokacija)", conn);
                cmdFn.Parameters.AddWithValue("@idLokacija", idLokacija);
                var result = cmdFn.ExecuteScalar();

                if (result == null || result == DBNull.Value)
                    Console.WriteLine("На овој локацији нема евидентираних узорака.");
                else
                    Console.WriteLine($"{{\"BrojUzoraka\": {result}}}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }

        public static void ProsecnaVrednost()
        {
            Console.WriteLine("\n=== Просечна вредност мерења ===");

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz lokacija
                Console.WriteLine("\nДоступне локације:");
                Console.WriteLine($"{"ID",-5} {"Назив",-25} {"Тип",-20}");
                Console.WriteLine(new string('-', 52));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_LOKACIJA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdLokacija"],-5} " +
                            $"{reader["Naziv"],-25} " +
                            $"{reader["TipLokacije"],-20}");

                Console.Write("\nID локације: ");
                if (!int.TryParse(Console.ReadLine(), out int idLokacija))
                {
                    Console.WriteLine("Неважећи ID локације.");
                    return;
                }

                // Prikaz parametara
                Console.WriteLine("\nДоступни параметри:");
                Console.WriteLine($"{"ID",-5} {"Назив",-30} {"Јединица мере",-15}");
                Console.WriteLine(new string('-', 52));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_PARAMETARA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdParametar"],-5} " +
                            $"{reader["Naziv"],-30} " +
                            $"{reader["JedinicaMere"],-15}");

                Console.Write("\nID параметра: ");
                if (!int.TryParse(Console.ReadLine(), out int idParametar))
                {
                    Console.WriteLine("Неважећи ID параметра.");
                    return;
                }

                using var cmdFn = new SqlCommand(
                    "SELECT api_iti.ProsecnaVrednost(@idLokacija, @idParametar)", conn);
                cmdFn.Parameters.AddWithValue("@idLokacija", idLokacija);
                cmdFn.Parameters.AddWithValue("@idParametar", idParametar);
                var result = cmdFn.ExecuteScalar();

                if (result == null || result == DBNull.Value)
                    Console.WriteLine(
                        "Нема евидентираних мерења за овај параметар на овој локацији.");
                else
                    Console.WriteLine($"{{\"ProsecnaVrednost\": {result}}}");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }


        private static string FormatJson(string json)
        {
            try
            {
                var parsed = JsonDocument.Parse(json);
                return JsonSerializer.Serialize(
                    parsed,
                    new JsonSerializerOptions
                    {
                        WriteIndented = true,
                        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
                    });
            }
            catch
            {
                return json;
            }
        }
        public static void TestirajZabranjeniPristup()
        {
            Console.WriteLine("\n=== Тест безбедносног слоја ===");
            Console.WriteLine("Покушај приступа api_mn објекту из ITI апликације...");

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand(
                    "SELECT TOP 1 * FROM api_mn.PROJEKTI_STATISTIKA", conn);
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