# Naucna Ekspedicija

Softversko rešenje za upravljanje istraživačkim projektima, izgrađeno na slojevitoj SQL Server arhitekturi sa dve C# konzolne aplikacije namenjene različitim korisničkim ulogama.

**Stek:** C# · .NET Core · SQL Server (T-SQL) · SSMS · JSON

---

## Arhitektura

Baza je organizovana kroz tri šeme radi jasne podele odgovornosti:

| Šema      | Uloga                                                             |
| --------- | ----------------------------------------------------------------- |
| `impl`    | Tabele i primarna logika — zabranjen direktan pristup korisnicima |
| `spec`    | Poslovna logika, pogledi i enkriptovane funkcije                  |
| `api_iti` | Interfejs za terenske operativce (JSON izlaz)                     |
| `api_mn`  | Interfejs za analitičare ministarstva (statistika i budžet)       |

Proračunati atributi (`UkupanTrosak`, `UkupanBrojUzoraka`) održavaju se automatski kroz trigere. Poslovna pravila obuhvataju kontrolu budžeta, hronološki integritet datuma i ograničenje prikupljanja uzoraka isključivo na članove sa titulom *Naučnik*.

---

## Pokretanje

**1. Baza podataka** — pokrenuti SQL skripte u SSMS-u sledećim redosledom:

```text
11_KreiranjeBaze → 13_KreiranjeTabela → 16_Impl_Pomocne_Procedure
→ 17_Funkcije_Procedure_Spec → 19_Trigeri_Impl → 21_Pogledi_Spec
→ 23_Sigurnost_Role → 25_API_ITI_Operativa → 27_API_MN_Analitika
→ 15_UnosDemoPodataka → 31_testovi_fz → 33_testovi_nfz
```

**2. Connection string** — podesiti u konfiguracionom fajlu aplikacije:

```text
Server=ime_servera;Database=NaucnaEkspedicija;Trusted_Connection=True;
```

> Vrednost `Server` zavisi od lokalne SQL Server instalacije (npr. `localhost`, `.\SQLEXPRESS`, `(localdb)\MSSQLLocalDB`).

**3. Aplikacije** — pokrenuti `ITI` ili `MN` projekat iz Visual Studio-a, ili:

```bash
dotnet run
```
