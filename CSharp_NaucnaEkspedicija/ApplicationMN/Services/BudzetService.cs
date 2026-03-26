using Microsoft.Data.SqlClient;
using System.Data;

namespace ApplicationMN.Services
{
    public static class BudzetService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void PromeniBudzet()
        {
            Console.WriteLine("\n=== Промена буџета пројекта ===");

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

                Console.Write("Нови буџет: ");
                if (!decimal.TryParse(Console.ReadLine(), out decimal noviBudzet))
                {
                    Console.WriteLine("Неважећи износ.");
                    return;
                }

                using var cmdUpdate = new SqlCommand("api_mn.PromeniBudzetProjekta", conn);
                cmdUpdate.CommandType = CommandType.StoredProcedure;
                cmdUpdate.Parameters.AddWithValue("@idProjekat", idProjekat);
                cmdUpdate.Parameters.AddWithValue("@noviBudzet", noviBudzet);
                cmdUpdate.ExecuteNonQuery();

                Console.WriteLine("\nБуџет је успешно ажуриран.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
    }
}