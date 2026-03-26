using ApplicationMN.Services;

namespace ApplicationMN
{
    internal class Program
    {
        static void Main(string[] args)
        {
            Console.OutputEncoding = System.Text.Encoding.UTF8;
            Console.InputEncoding = System.Text.Encoding.UTF8; 
            var db = new DatabaseConnection();
            using var conn = db.GetOpenConnection();
            Console.WriteLine("Кonekcija uspešna!");

            while (true)
            {
                Console.Clear();
                Console.WriteLine("=== Министарство науке ===");
                Console.WriteLine("1. Пројекти са потрошњом преко 80% буџета");
                Console.WriteLine("2. Статистика локација");
                Console.WriteLine("3. Научници на пројектима");
                Console.WriteLine("4. Преглед опреме");
                Console.WriteLine("5. Ранг листа — узорци по локацији");
                Console.WriteLine("6. Ранг листа — научници по локацији");
                Console.WriteLine("7. Ранг листа — трошкови по локацији");
                Console.WriteLine("8. Детаљи ангажовања по пројекту");
                Console.WriteLine("9. Промени буџет пројекта");
                Console.WriteLine("10. Број ангажованих чланова на пројекту");
                Console.WriteLine("11. Тест безбедносног слоја");
                Console.WriteLine("0. Излаз");
                Console.Write("\nИзбор: ");

                var izbor = Console.ReadLine();

                switch (izbor)
                {
                    case "1": StatistikaService.PrikaziProjekte(); break;
                    case "2": StatistikaService.PrikaziLokacije(); break;
                    case "3": StatistikaService.PrikaziNaucnike(); break;
                    case "4": StatistikaService.PrikaziOpremu(); break;
                    case "5": StatistikaService.PrikaziTop3Uzorci(); break;
                    case "6": StatistikaService.PrikaziTop3Naucnici(); break;
                    case "7": StatistikaService.PrikaziTop3Troskovi(); break;
                    case "8": StatistikaService.PrikaziAngazovanja(); break;
                    case "9": BudzetService.PromeniBudzet(); break;
                    case "10": StatistikaService.BrojAngazovanihClanova(); break;
                    case "11": StatistikaService.TestirajZabranjeniPristup(); break;
                    case "0": return;
                    default: Console.WriteLine("Неважећи избор."); break;
                }

                Console.WriteLine("\nПритисни Enter за наставак...");
                Console.ReadLine();
            }
        }
    }
}
