using Microsoft.Data.SqlClient;
using System.Data;

namespace ApplicationITI.Services
{
    public static class AngazovanjeService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void UbaciAngazovanje()
        {
            Console.WriteLine("\n=== Унос новог ангажовања ===");

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz projekata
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

                Console.Write("\nID пројекта: ");
                if (!int.TryParse(Console.ReadLine(), out int idProjekat))
                {
                    Console.WriteLine("Неважећи ID пројекта.");
                    return;
                }

                // Prikaz članova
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

                Console.Write("\nID члана тима: ");
                if (!int.TryParse(Console.ReadLine(), out int idClan))
                {
                    Console.WriteLine("Неважећи ID члана.");
                    return;
                }

                Console.Write("Датум почетка (yyyy-MM-dd): ");
                if (!DateTime.TryParse(Console.ReadLine(), out DateTime datum))
                {
                    Console.WriteLine("Неважећи датум.");
                    return;
                }

                Console.Write("Улога (почети великим ћириличним словом): ");
                var uloga = Console.ReadLine();
                if (string.IsNullOrWhiteSpace(uloga))
                {
                    Console.WriteLine("Улога не сме бити празна.");
                    return;
                }

                // Unos angažovanja
                using var cmdInsert = new SqlCommand("api_iti.UbaciAngazovanje", conn);
                cmdInsert.CommandType = CommandType.StoredProcedure;
                cmdInsert.Parameters.AddWithValue("@idProjekat", idProjekat);
                cmdInsert.Parameters.AddWithValue("@idClan", idClan);
                cmdInsert.Parameters.AddWithValue("@datumPocetka", DateOnly.FromDateTime(datum));
                cmdInsert.Parameters.AddWithValue("@uloga", uloga);
                cmdInsert.ExecuteNonQuery();

                Console.WriteLine("\nАнгажовање је успешно евидентирано.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
    }
}