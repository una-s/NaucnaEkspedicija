# Scientific Expedition

A software solution for managing scientific research projects, built on a layered SQL Server architecture with two C# console applications designed for different user roles.

**Tech Stack:** C# · .NET Core · SQL Server (T-SQL) · SQL Server Management Studio (SSMS) · JSON

---

## Architecture

The database is organized into four schemas to provide a clear separation of responsibilities:

| Schema    | Purpose                                                                   |
| --------- | ------------------------------------------------------------------------- |
| `impl`    | Tables and core implementation logic. Direct user access is restricted.   |
| `spec`    | Business logic, views, and encrypted database functions.                  |
| `api_iti` | API layer for field operators, returning data in JSON format.             |
| `api_mn`  | API layer for ministry analysts, providing statistics and budget reports. |

Computed attributes (`UkupanTrosak`, `UkupanBrojUzoraka`) are maintained automatically using database triggers. Business rules enforce budget constraints, chronological consistency of dates, and ensure that sample collection can only be performed by team members with the *Scientist* title.

---

## Getting Started

### 1. Database Setup

Execute the SQL scripts in SQL Server Management Studio (SSMS) in the following order:

```text
11_KreiranjeBaze
→ 13_KreiranjeTabela
→ 16_Impl_Pomocne_Procedure
→ 17_Funkcije_Procedure_Spec
→ 19_Trigeri_Impl
→ 21_Pogledi_Spec
→ 23_Sigurnost_Role
→ 25_API_ITI_Operativa
→ 27_API_MN_Analitika
→ 15_UnosDemoPodataka
→ 31_testovi_fz
→ 33_testovi_nfz
```

### 2. Configure the Connection String

Update the application's configuration file with your SQL Server connection string:

```text
Server=YOUR_SERVER_NAME;Database=NaucnaEkspedicija;Trusted_Connection=True;
```

> The `Server` value depends on your local SQL Server installation (e.g. `localhost`, `.\SQLEXPRESS`, or `(localdb)\MSSQLLocalDB`).

### 3. Run the Application

Start either the `ITI` or `MN` project from Visual Studio, or run the application from the command line:

```bash
dotnet run
```
