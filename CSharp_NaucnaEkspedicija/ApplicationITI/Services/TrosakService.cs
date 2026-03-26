using Microsoft.Data.SqlClient;
using System.Data;

namespace ApplicationITI.Services
{
    public static class TrosakService
    {
        private static readonly DatabaseConnection _db = new DatabaseConnection();

        public static void UbaciTrosak()
        {
            Console.WriteLine("\n=== Унос новог трошка ===");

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

                Console.Write("Датум трошка (yyyy-MM-dd): ");
                if (!DateTime.TryParse(Console.ReadLine(), out DateTime datum))
                {
                    Console.WriteLine("Неважећи датум.");
                    return;
                }

                Console.Write("Опис трошка: ");
                var opis = Console.ReadLine();

                Console.Write("Износ: ");
                if (!decimal.TryParse(Console.ReadLine(), out decimal iznos))
                {
                    Console.WriteLine("Неважећи износ.");
                    return;
                }

                // Unos troška
                using var cmdInsert = new SqlCommand("api_iti.UbaciTrosak", conn);
                cmdInsert.CommandType = CommandType.StoredProcedure;
                cmdInsert.Parameters.AddWithValue("@idProjekat", idProjekat);
                cmdInsert.Parameters.AddWithValue("@idClan", idClan);
                cmdInsert.Parameters.AddWithValue("@datum", DateOnly.FromDateTime(datum));
                cmdInsert.Parameters.AddWithValue("@opis", opis);
                cmdInsert.Parameters.AddWithValue("@iznos", iznos);
                cmdInsert.ExecuteNonQuery();

                Console.WriteLine("\nТрошак је успешно евидентиран.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
        public static void ObrisiTrosak()
        {
            Console.WriteLine("\n=== Брисање трошка ===");

            Console.Write("ID трошка: ");
            if (!int.TryParse(Console.ReadLine(), out int idTrosak))
            {
                Console.WriteLine("Неважећи ID трошка.");
                return;
            }

            Console.Write($"Да ли сте сигурни да желите да обришете трошак {idTrosak}? (1-да / 0-не): ");
            if (Console.ReadLine() != "1")
            {
                Console.WriteLine("Брисање отказано.");
                return;
            }

            try
            {
                using var conn = _db.GetOpenConnection();
                using var cmd = new SqlCommand("api_iti.ObrisiTrosak", conn);
                cmd.CommandType = CommandType.StoredProcedure;

                cmd.Parameters.AddWithValue("@idTrosak", idTrosak);

                cmd.ExecuteNonQuery();

                Console.WriteLine("Трошак је успешно обрисан.");
            }
            catch (SqlException ex)
            {
                Console.WriteLine($"Грешка: {ex.Message}");
            }
        }
    }
}