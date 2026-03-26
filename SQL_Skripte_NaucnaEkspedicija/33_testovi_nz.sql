-- =====================================================
-- TEST NZ-1: Назив базе и колација
-- Очекивано: База се зове NaucnaEkspedicija и
-- подржава српску ћирилицу
-- =====================================================
SELECT
    name                AS NazivBaze,
    collation_name      AS Kolacija
FROM sys.databases
WHERE name = N'NaucnaEkspedicija';
GO

-- =====================================================
-- TEST NZ-2: Формат за ITI — JSON
-- Очекивано: api_iti процедуре враћају JSON формат
-- =====================================================
EXEC api_iti.DajUzorakKaoJSON @idUzorak = 1;
GO

-- =====================================================
-- TEST NZ-3: Формат за MN — релациони DataSet
-- Очекивано: api_mn пogledi враћају релационе табеле
-- =====================================================
SELECT TOP 3 * FROM api_mn.PROJEKTI_STATISTIKA;
GO

-- =====================================================
-- TEST NZ-4: Хијерархија имплементације
-- Декларативно → Тригери → Процедуре
-- Очекивано: Приказ свих објеката по слојевима
-- =====================================================
SELECT
    s.name          AS Sloj,
    o.type_desc     AS TipObjekta,
    COUNT(*)        AS BrojObjekata
FROM sys.objects    o
JOIN sys.schemas    s ON o.schema_id = s.schema_id
WHERE s.name IN ('impl', 'spec', 'api_iti', 'api_mn')
  AND o.type IN ('U', 'TR', 'P', 'FN', 'V')
GROUP BY s.name, o.type_desc
ORDER BY s.name, o.type_desc;
GO

-- =====================================================
-- TEST NZ-4: Провера декларативних механизама
-- Очекивано: CHECK constrainti постоје на табелама
-- =====================================================
SELECT
    t.name          AS Tabela,
    cc.name         AS Constraint_Naziv,
    cc.definition   AS Definicija
FROM sys.check_constraints cc
JOIN sys.tables            t  ON cc.parent_object_id = t.object_id
JOIN sys.schemas           s  ON t.schema_id         = s.schema_id
WHERE s.name = 'impl'
ORDER BY t.name;
GO

-- =====================================================
-- TEST NZ-4: Провера тригера
-- Очекивано: Сви тригери постоје у impl схеми
-- =====================================================
SELECT
    t.name          AS Tabela,
    tr.name         AS Triger,
    tr.type_desc    AS Tip
FROM sys.triggers  tr
JOIN sys.tables    t  ON tr.parent_id = t.object_id
JOIN sys.schemas   s  ON t.schema_id  = s.schema_id
WHERE s.name = 'impl'
ORDER BY t.name;
GO

-- =====================================================
-- TEST NZ-5: NULL колоне су експлицитно дефинисане
-- Очекивано: UkupanTrosak и UkupanBrojUzoraka
-- дозвољавају NULL вредности
-- =====================================================
SELECT
    t.name          AS Tabela,
    c.name          AS Kolona,
    c.is_nullable   AS DozvoljavaNULL
FROM sys.columns   c
JOIN sys.tables    t  ON c.object_id  = t.object_id
JOIN sys.schemas   s  ON t.schema_id  = s.schema_id
WHERE s.name = 'impl'
  AND c.name IN ('UkupanTrosak', 'UkupanBrojUzoraka')
ORDER BY t.name;
GO

-- =====================================================
-- TEST NZ-6: Функција UkupanTrosakProjekta
-- Очекивано: Функција постоји и враћа исправне
-- вредности за све пројекте
-- =====================================================
SELECT
    p.Naziv                                          AS Projekat,
    api_mn.UkupanTrosakProjekta(p.IdProjekat)        AS UkupanTrosak
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST NZ-7: Функција ProsecnaVrednost
-- Очекивано: Функција постоји и враћа просек
-- =====================================================
SELECT
    l.Naziv                                          AS Lokacija,
    p.Naziv                                          AS Parametar,
    api_mn.ProsecnaVrednost(l.IdLokacija,
                            p.IdParametar)           AS ProsecnaVrednost
FROM impl.tblLokacija  l
CROSS JOIN impl.tblParametar p
ORDER BY l.IdLokacija, p.IdParametar;
GO

-- =====================================================
-- TEST NZ-8: Функција BrojAngazovanihClanova
-- Очекивано: Функција постоји и враћа број чланова
-- =====================================================
SELECT
    p.Naziv                                          AS Projekat,
    api_mn.BrojAngazovanihClanova(p.IdProjekat)      AS BrojClanova
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST NZ-9: Погледи за статистику и ранг листе
-- Очекивано: Сви погледи постоје у spec и api слојевима
-- =====================================================
SELECT
    s.name          AS Shema,
    o.name          AS NazivPogleda
FROM sys.objects    o
JOIN sys.schemas    s ON o.schema_id = s.schema_id
WHERE s.name IN ('spec', 'api_iti', 'api_mn')
  AND o.type = 'V'
ORDER BY s.name, o.name;
GO

-- =====================================================
-- TEST NZ-10: SSS Архитектура — слојеви impl→spec→api
-- Очекивано: Сви слојеви постоје са одговарајућим
-- објектима
-- =====================================================
SELECT
    s.name          AS Sloj,
    COUNT(*)        AS BrojObjekata
FROM sys.objects    o
JOIN sys.schemas    s ON o.schema_id = s.schema_id
WHERE s.name IN ('impl', 'spec', 'api_iti', 'api_mn')
  AND o.type IN ('U', 'TR', 'P', 'FN', 'V')
GROUP BY s.name
ORDER BY
    CASE s.name
        WHEN 'impl'    THEN 1
        WHEN 'spec'    THEN 2
        WHEN 'api_iti' THEN 3
        WHEN 'api_mn'  THEN 4
    END;
GO

-- =====================================================
-- TEST NZ-11: Апликационе улоге
-- Очекивано: DataProviderITI и DataProviderMN постоје
-- =====================================================
SELECT
    name            AS NazivUloge,
    type_desc       AS Tip
FROM sys.database_principals
WHERE type = 'A'
  AND name IN ('DataProviderITI', 'DataProviderMN');
GO

-- =====================================================
-- TEST NZ-12: Специјализоване API схеме
-- Очекивано: api_iti и api_mn схеме постоје
-- =====================================================
SELECT
    name            AS NazivSheme
FROM sys.schemas
WHERE name IN ('impl', 'spec', 'api_iti', 'api_mn')
ORDER BY name;
GO

-- =====================================================
-- TEST NZ-13: Правила именовања
-- Очекивано: Табеле имају префикс tbl,
-- тригери имају префикс trg, индекси idx
-- =====================================================
SELECT
    s.name          AS Shema,
    o.name          AS NazivObjekta,
    o.type_desc     AS Tip,
  CASE
    WHEN o.type = 'U'  AND o.name LIKE 'tbl%'
        THEN 'OK'
    WHEN o.type = 'TR' AND o.name LIKE 'trg%'
        THEN 'OK'
    WHEN o.type = 'V'  AND s.name = 'impl'
     AND o.name LIKE 'vw%'
        THEN 'OK'
    WHEN o.type = 'P'  AND s.name = 'impl'
     AND o.name LIKE 'upr%'
        THEN 'OK'                          -- ← ovo dodaj
    WHEN o.type = 'FN' AND s.name = 'impl'
     AND o.name LIKE 'fns%'
        THEN 'OK'                          -- ← i ovo
    WHEN o.type IN ('P', 'FN', 'V')
     AND s.name NOT IN ('impl')
        THEN 'OK — API/spec објекат'
    ELSE 'ПРОВЕРИТИ'
END AS StatusImena
FROM sys.objects    o
JOIN sys.schemas    s ON o.schema_id = s.schema_id
WHERE s.name IN ('impl', 'spec', 'api_iti', 'api_mn')
  AND o.type IN ('U', 'TR', 'P', 'FN', 'V')
ORDER BY s.name, o.type_desc, o.name;
GO

-- =====================================================
-- TEST NZ-14 и NZ-15: C# апликације
-- Напомена: Тестирање кроз покретање апликација
-- ApplicationITI и ApplicationMN које приступају
-- бази искључиво преко својих апликационих улога
-- =====================================================
-- Верификација да логини постоје
SELECT
    name            AS Login,
    type_desc       AS Tip
FROM sys.server_principals
WHERE name IN ('AppITI', 'AppMN');
GO

/*
НЗ-14 — ApplicationITI:
1. Апликација постоји и покреће се ✓
2. Користи sp_setapprole са DataProviderITI улогом ✓
3. Све операције позивају искључиво api_iti објекте ✓
4. Покушај приступа api_mn објектима даје грешку ✓ — опција 11

НЗ-15 — ApplicationMN:
1. Апликација постоји и покреће се ✓
2. Користи sp_setapprole са DataProviderMN улогом ✓
3. Све операције позивају искључиво api_mn објекте ✓
4. Покушај приступа api_iti објектима даје грешку ✓ — опција 12
*/



