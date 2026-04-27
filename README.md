# Научна Експедиција

Софтверско решење за управљање истраживачким пројектима, изграђено на слојевитој SQL Server архитектури са две C# конзолне апликације намењене различитим корисничким улогама.

**Стек:** C# · .NET Core · SQL Server (T-SQL) · SSMS · JSON

---

## Архитектура

База је организована кроз три шеме ради јасне поделе одговорности:

| Шема | Улога |
|------|-------|
| `impl` | Табеле и примарна логика — забрањен директан приступ корисницима |
| `spec` | Пословна логика, погледи и енкриптоване функције |
| `api_iti` | Интерфејс за теренске оперативце (JSON излаз) |
| `api_mn` | Интерфејс за аналитичаре министарства (статистика и буџет) |

Прорачунати атрибути (`UkupanTrosak`, `UkupanBrojUzoraka`) одржавају се аутоматски кроз тригере. Пословна правила обухватају контролу буџета, хронолошки интегритет датума и ограничење прикупљања узорака искључиво на чланове са титулом *Научник*.

---

## Покретање

**1. База података** — покренути SQL скрипте у SSMS-у следећим редоследом:

```
11_KreiranjeBaze → 13_KreiranjeTabela → 16_Impl_Pomocne_Procedure
→ 17_Funkcije_Procedure_Spec → 19_Trigeri_Impl → 21_Pogledi_Spec
→ 23_Sigurnost_Role → 25_API_ITI_Operativa → 27_API_MN_Analitika
→ 15_UnosDemoPodataka → 31_testovi_fz → 33_testovi_nfz
```

**2. Connection string** — подесити у конфигурационом фајлу апликације:

```
Server=ime_servera;Database=NaucnaEkspedicija;Trusted_Connection=True;
```

> Вредност `Server` зависи од локалне SQL Server инсталације (нпр. `localhost`, `.\SQLEXPRESS`, `(localdb)\MSSQLLocalDB`).

**3. Апликације** — покренути `ITI` или `MN` пројекат из Visual Studio-а, или:

```bash
dotnet run
```
