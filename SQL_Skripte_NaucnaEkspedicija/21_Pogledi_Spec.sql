/*
**	ПРОЈЕКАТ:	Научна експедицијa (NaucnaEkspedicija)
**	ДАТОТЕКА:	21_Pogledi_Spec.sql
**	ОПИС:		Креирање погледа (Views) у схеми [spec].
**              Реализација извештаја из ФЗ-20, 21, 22, 23 и 25.
**	АУТОР:		Уна Станковић
*/

USE [NaucnaEkspedicija];
GO

-- ===========================================================================
-- 1. Ранг листа локација (ФЗ-20)
-- Приказ локација по броју узорака, броју научника и трошковима
-- ===========================================================================
CREATE OR ALTER VIEW spec.vw_RANKING_LOKACIJA
WITH ENCRYPTION
AS
SELECT 
    l.Naziv AS Lokacija,
    ISNULL(l.UkupanBrojUzoraka, 0) AS BrojUzoraka,
    
    -- (ii) број ангажованих научника на тој локацији
    (SELECT COUNT(DISTINCT uz.IdClan) 
     FROM impl.vwUzorak uz
     JOIN impl.vwClanTima ct ON uz.IdClan = ct.IdClan
     WHERE uz.IdLokacija = l.IdLokacija 
       AND ct.Vrsta = N'Научник') AS BrojNaucnikaNaLokaciji,
    
    -- (iii) укупни остварени трошак на тој локацији
    -- Везујемо трошкове према томе где су чланови пројекта прикупљали узорке
    (SELECT SUM(tr.Iznos) 
     FROM impl.vwTrosak tr
     WHERE EXISTS (
         SELECT 1 FROM impl.vwUzorak uz 
         WHERE uz.IdLokacija = l.IdLokacija --узорак је на ово локацији
           AND uz.IdProjekat = tr.IdProjekat --узорак и трошак припадају истом пројекту
           AND uz.IdClan = tr.IdClan --узорак и трошак припадају истом члану
     )) AS UkupniTroskoviNaLokaciji
FROM impl.vwLokacija l;
GO
--(i)
CREATE OR ALTER VIEW spec.vw_TOP3_LOKACIJE_UZORCI
AS
SELECT TOP 3 
    Lokacija, 
    BrojUzoraka
FROM spec.vw_RANKING_LOKACIJA
ORDER BY BrojUzoraka DESC;
GO
--(ii)
CREATE OR ALTER VIEW spec.vw_TOP3_LOKACIJE_NAUCNICI
AS
SELECT TOP 3 
    Lokacija, 
    BrojNaucnikaNaLokaciji
FROM spec.vw_RANKING_LOKACIJA
ORDER BY BrojNaucnikaNaLokaciji DESC;
GO
--(iii)
CREATE OR ALTER VIEW spec.vw_TOP3_LOKACIJE_TROSKOVI
AS
SELECT TOP 3 
    Lokacija, 
    UkupniTroskoviNaLokaciji
FROM spec.vw_RANKING_LOKACIJA
ORDER BY UkupniTroskoviNaLokaciji DESC;
GO

-- ===========================================================================
-- 2. Научници и њихови пројекти (ФЗ-21)
-- Списак научника са називима пројеката и њиховим титулама
-- ===========================================================================
CREATE OR ALTER VIEW spec.vw_NAUCNICI_NA_PROJEKTIMA
WITH ENCRYPTION
AS
SELECT 
    c.Ime + ' ' + c.Prezime AS Naucnik,
    n.Titula,
    p.Naziv AS Projekat,
    an.Uloga
FROM impl.vwClanTima c
JOIN impl.vwNaucnik n      ON c.IdClan      = n.IdClan
JOIN impl.vwAngazovanje an ON c.IdClan      = an.IdClan
JOIN impl.vwProjekat p     ON an.IdProjekat = p.IdProjekat;
GO

-- 3. Приказ критичних узорака (ФЗ-23)
-- Критичне границе: pH воде > 8, Темп воде > 35°C, Азот у земљишту > 10 mg/l
-- ===========================================================================
CREATE OR ALTER VIEW spec.vw_KRITICNI_UZORCI
WITH ENCRYPTION
AS
SELECT 
    u.IdUzorak,
    u.TipUzorka,
    par.Naziv AS Parametar,
    m.Vrednost,
    par.JedinicaMere,
    l.Naziv AS Lokacija,
    u.VremePrikupljanja
FROM impl.vwMerenje m
JOIN impl.vwUzorak    u   ON m.IdUzorak    = u.IdUzorak
JOIN impl.vwParametar par ON m.IdParametar = par.IdParametar
JOIN impl.vwLokacija  l   ON u.IdLokacija  = l.IdLokacija
WHERE 
    -- 1. Киселост воде већа од 8
    (par.Naziv = N'Киселост' AND u.TipUzorka = N'Вода' AND m.Vrednost > 8.0)
    
    OR 
    
    -- 2. Температура воде већа од 35 степени
    (par.Naziv = N'Температура' AND u.TipUzorka = N'Вода' AND m.Vrednost > 35.0)
    
    OR 
    
    -- 3. Концентрација азота у земљишту већа од 10 mg/l
    (par.Naziv = N'Концентрација азота' AND u.TipUzorka = N'Земљиште' AND m.Vrednost > 10.0);
GO

-- ===========================================================================
-- 4. Пројекти са прекорачењем буџета преко 80% (ФЗ-25)
-- ===========================================================================
CREATE OR ALTER VIEW spec.vw_PROJEKTI_ALARM_BUDZET
WITH ENCRYPTION
AS
SELECT 
    Naziv AS Projekat,
    Budzet,
    ISNULL(UkupanTrosak, 0) AS Potroseno,
    Budzet - ISNULL(UkupanTrosak, 0) AS PreostaloSredstava,
    (ISNULL(UkupanTrosak, 0) / Budzet) * 100 AS ProcenatPotrosnje
FROM impl.vwProjekat
WHERE (ISNULL(UkupanTrosak, 0) / Budzet) >= 0.8;
GO

-- Поглед који спаја логистичаре, њихову опрему и пројекте на којима раде
CREATE OR ALTER VIEW spec.vw_LOGISTIKA_I_OPREMA
WITH ENCRYPTION
AS
SELECT 
    c.Ime + ' ' + c.Prezime AS Logisticar,
    l.KategorijaDozvole,
    l.ZaduzenaOprema,
    p.Naziv AS Projekat,
    an.DatumPocetka
FROM impl.vwClanTima c
JOIN impl.vwLogisticar  l  ON c.IdClan      = l.IdClan
JOIN impl.vwAngazovanje an ON c.IdClan      = an.IdClan
JOIN impl.vwProjekat    p  ON an.IdProjekat = p.IdProjekat;
GO

-- преглед локација по узорку
CREATE OR ALTER VIEW spec.vw_UZORCI_KOMPLET
WITH ENCRYPTION
AS
SELECT 
    u.IdUzorak,
    u.TipUzorka,
    l.Naziv AS Lokacija,
    l.GeografskaSirina,
    l.GeografskaDuzina,
    u.VremePrikupljanja,
    u.IdProjekat,
    u.IdClan
FROM impl.vwUzorak   u
JOIN impl.vwLokacija l ON u.IdLokacija = l.IdLokacija;
GO

--преглед локација
CREATE OR ALTER VIEW spec.vw_LOKACIJE_PREGLED
WITH ENCRYPTION
AS
SELECT
    l.IdLokacija,
    l.Naziv,
    l.TipLokacije,
    l.UkupanBrojUzoraka
FROM impl.vwLokacija l;
GO

--детаљи ангажовања на пројекту
--лефт јоин јер члан може имати 0 трошкова или узорака па да не изгубимо те редове
CREATE OR ALTER VIEW spec.vw_ANGAZOVANJE_DETALJI
WITH ENCRYPTION
AS
SELECT
    a.IdProjekat,
    p.Naziv              AS Projekat,
    ct.IdClan,
    ct.Ime + ' ' + ct.Prezime AS ClanTima,
    ct.Vrsta,
    a.Uloga,
    a.DatumPocetka,
    -- број узорака се рачуна одвојено
    (SELECT COUNT(*) FROM impl.vwUzorak u
     WHERE u.IdProjekat = a.IdProjekat
       AND u.IdClan     = a.IdClan) AS BrojUzoraka,

    -- сума трошкова се рачуна одвојено
    (SELECT SUM(t.Iznos) FROM impl.vwTrosak t
     WHERE t.IdProjekat = a.IdProjekat
       AND t.IdClan     = a.IdClan) AS UkupanTrosak
FROM impl.vwAngazovanje a
JOIN impl.vwProjekat  p  ON a.IdProjekat = p.IdProjekat
JOIN impl.vwClanTima  ct ON a.IdClan     = ct.IdClan;
GO

-- impl.vwProjekat
CREATE OR ALTER VIEW impl.vwProjekat
AS
SELECT IdProjekat, Naziv, DatumOd, Budzet, UkupanTrosak
FROM impl.tblProjekat;
GO

-- impl.vwLokacija
CREATE OR ALTER VIEW impl.vwLokacija
AS
SELECT IdLokacija, Naziv, TipLokacije, GeografskaSirina,
       GeografskaDuzina, UkupanBrojUzoraka
FROM impl.tblLokacija;
GO

-- impl.vwClanTima
CREATE OR ALTER VIEW impl.vwClanTima
AS
SELECT IdClan, Ime, Prezime, BrojPasosa, Vrsta
FROM impl.tblClanTima;
GO

-- impl.vwNaucnik
CREATE OR ALTER VIEW impl.vwNaucnik
AS
SELECT IdClan, Titula, UzaNaucnaOblast
FROM impl.tblNaucnik;
GO

-- impl.vwLogisticar
CREATE OR ALTER VIEW impl.vwLogisticar
AS
SELECT IdClan, KategorijaDozvole, ZaduzenaOprema
FROM impl.tblLogisticar;
GO

-- impl.vwAngazovanje
CREATE OR ALTER VIEW impl.vwAngazovanje
AS
SELECT IdProjekat, IdClan, DatumPocetka, Uloga
FROM impl.tblAngazovanje;
GO

-- impl.vwUzorak
CREATE OR ALTER VIEW impl.vwUzorak
AS
SELECT IdUzorak, TipUzorka, VremePrikupljanja,
       IdLokacija, IdProjekat, IdClan
FROM impl.tblUzorak;
GO

-- impl.vwMerenje
CREATE OR ALTER VIEW impl.vwMerenje
AS
SELECT IdUzorak, RB, Vrednost, IdParametar
FROM impl.tblMerenje;
GO

-- impl.vwTrosak
CREATE OR ALTER VIEW impl.vwTrosak
AS
SELECT IdTrosak, Datum, Opis, Iznos, IdProjekat, IdClan
FROM impl.tblTrosak;
GO

-- impl.vwParametar
CREATE OR ALTER VIEW impl.vwParametar
AS
SELECT IdParametar, Naziv, JedinicaMere
FROM impl.tblParametar;
GO

CREATE OR ALTER VIEW spec.vw_PROJEKTI_PREGLED
WITH ENCRYPTION
AS
SELECT IdProjekat, Naziv, DatumOd
FROM impl.vwProjekat;
GO

CREATE OR ALTER VIEW spec.vw_CLANOVI_PREGLED
WITH ENCRYPTION
AS
SELECT IdClan, Ime + N' ' + Prezime AS ImePrezime, Vrsta
FROM impl.vwClanTima;
GO

CREATE OR ALTER VIEW spec.vw_PARAMETRI_PREGLED
WITH ENCRYPTION
AS
SELECT IdParametar, Naziv, JedinicaMere
FROM impl.vwParametar;
GO
PRINT N'Погледи у схеми [spec] су успешно креирани.';