using ApplicationITI.Services;

namespace ApplicationITI
{
    internal class Program
    {
        static void Main(string[] args)
        {
            Console.OutputEncoding = System.Text.Encoding.UTF8;
            var db = new DatabaseConnection();
            using var conn = db.GetOpenConnection();
            Console.WriteLine("Кonekcija uspešna!");


         
            Console.OutputEncoding = System.Text.Encoding.UTF8;
            Console.InputEncoding = System.Text.Encoding.UTF8;

            while (true)
            {
                Console.Clear();

                Console.WriteLine("\n=== Институт за теренска истраживања ===");
                Console.WriteLine("1. Унос узорка");
                Console.WriteLine("2. Евидентирање мерења");
                Console.WriteLine("3. Преглед терена са GPS");
                Console.WriteLine("4. Критични узорци");
                Console.WriteLine("5. Узорак као JSON");
                Console.WriteLine("6. Унос трошка");
                Console.WriteLine("7. Брисање трошка");
                Console.WriteLine("8. Унос ангажовања");
                Console.WriteLine("9. Број узорака на локацији");
                Console.WriteLine("10. Просечна вредност мерења на локацији");
                Console.WriteLine("11. Тест безбедносног слоја");
                Console.WriteLine("0. Излаз");
                Console.Write("\nИзбор: ");


                switch (Console.ReadLine())
                {
                    case "1": UzorakService.UbaciUzorak(); break;
                    case "2": MerenjeService.EvidentirajMerenje(); break;
                    case "3": UzorakService.PrikaziTeren(); break;
                    case "4": UzorakService.PrikaziKriticneUzorke(); break;
                    case "5": UzorakService.DajUzorakKaoJSON(); break;
                    case "6": TrosakService.UbaciTrosak(); break;
                    case "7": TrosakService.ObrisiTrosak(); break;
                    case "8": AngazovanjeService.UbaciAngazovanje(); break;
                    case "9": UzorakService.BrojUzorakaLokacije(); break;
                    case "10":UzorakService.ProsecnaVrednost(); break;
                    case "11":UzorakService.TestirajZabranjeniPristup(); break;
                    case "0": return;
                    default: Console.WriteLine("Неважећи избор."); break;
                }
            
                Console.WriteLine("\nПритисни Enter за наставак...");
                Console.ReadLine();
            }
        }
    }
}
