using Microsoft.Data.SqlClient;
using System.Data;

namespace ApplicationITI.Services
{
    public static class MerenjeService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void EvidentirajMerenje()
        {
            Console.WriteLine("\n=== Евидентирање мерења ===");

            try
            {
                using var conn = _db.GetOpenConnection();

                // Prikaz uzoraka
                Console.WriteLine("\nДоступни узорци:");
                Console.WriteLine($"{"ID",-5} {"Тип",-20} {"Локација",-25} {"Време",-20}");
                Console.WriteLine(new string('-', 72));
                using (var cmd = new SqlCommand(
                    "SELECT * FROM api_iti.PREGLED_UZORAKA", conn))
                using (var reader = cmd.ExecuteReader())
                    while (reader.Read())
                        Console.WriteLine(
                            $"{reader["IdUzorak"],-5} " +
                            $"{reader["TipUzorka"],-20} " +
                            $"{reader["Lokacija"],-25} " +
                            $"{Convert.ToDateTime(reader["VremePrikupljanja"]):g}");

                Console.Write("\nID узорка: ");
                if (!int.TryParse(Console.ReadLine(), out int idUzorak))
                {
                    Console.WriteLine("Неважећи ID узорка.");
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

                Console.Write("Вредност мерења: ");
                if (!decimal.TryParse(Console.ReadLine(), out decimal vrednost))
                {
                    Console.WriteLine("Неважећа вредност.");
                    return;
                }

                // Evidentiranje merenja
                using var cmdInsert = new SqlCommand("api_iti.EvidentirajMerenje", conn);
                cmdInsert.CommandType = CommandType.StoredProcedure;
                cmdInsert.Parameters.AddWithValue("@idUzorak", idUzorak);
                cmdInsert.Parameters.AddWithValue("@vrednost", vrednost);
                cmdInsert.Parameters.AddWithValue("@idParametar", idParametar);
                cmdInsert.ExecuteNonQuery();

                Console.WriteLine("\nМерење је успешно евидентирано.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
    }
}