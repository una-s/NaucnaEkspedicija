/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   25_API_ITI_Operativa.sql
**  ОПИС:       Јавни интерфејс за Институт за теренска истраживања (ИТИ).
**
**              Институт је надлежан за унос и ажурирање оперативних података
**              на терену. Овај слој омогућава:
**                - Евидентирање узорака, мерења и брисање трошкова
**                - Унос трошкова и ангажовања чланова тима  
**                - Приказ локација са ГПС координатама (доступним само ИТИ-ју)
**                - Извоз података о узорцима у JSON формату (НЗ-2)
**                - Увид у критичне узорке за хитну теренску реакцију (ФЗ-23)
**            
**              Све операције делегирају на spec слој.
**              Директан приступ impl слоју није дозвољен.
**  УЛОГА:      DataProviderITI
**  АУТОР:      Уна Станковић
*/
USE [NaucnaEkspedicija];
GO


-- ===========================================================================
-- Омотач за C# апликацију
-- ===========================================================================
CREATE OR ALTER PROCEDURE api_iti.UbaciUzorak
    @tipUzorka     NVARCHAR(50),
    @idLokacija    INT,
    @idProjekat    INT,
    @idClan        INT
    WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Wrapper само прослеђује параметре до spec процедуре која садржи сву логику
    EXEC spec.upr_InsertUzorak 
        @tipUzorka = @tipUzorka, 
        @idLokacija = @idLokacija, 
        @idProjekat = @idProjekat, 
        @idClan = @idClan;
END;
GO

-- ===========================================================================
-- ПРИКАЗ ПОДАТАКА СА ГПС КООРДИНАТАМА (За научнике на терену)
-- ===========================================================================
-- Преглед терена позива Спец поглед
CREATE OR ALTER VIEW api_iti.PREGLED_TERENA
WITH ENCRYPTION
AS
SELECT 
    IdUzorak, TipUzorka, Lokacija, GeografskaSirina, GeografskaDuzina, VremePrikupljanja
FROM spec.vw_UZORCI_KOMPLET;
GO

-- ===========================================================================
-- ИЗВОЗ ПОДАТАКА У JSON ФОРМАТУ (НЗ-2)
-- ===========================================================================
CREATE OR ALTER PROCEDURE api_iti.DajUzorakKaoJSON
    @idUzorak INT
    WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    SELECT spec.fns_UzorakKaoJSON(@idUzorak) AS UzorakJSON;
END;
GO

-- 1. Колико је до сада узорака на овој тачки (да знају да ли треба још)
CREATE OR ALTER FUNCTION api_iti.BrojUzorakaLokacije(@IdLokacija INT)
RETURNS INT
WITH ENCRYPTION
AS BEGIN
    -- Повлачимо из табеле коју ажурира тригер
    RETURN spec.fns_BrojUzorakaLokacije(@IdLokacija);
END;
GO

-- 2. Просечна вредност да упореде свој тренутни узорак са претходним
CREATE OR ALTER FUNCTION api_iti.ProsecnaVrednost(@IdLokacija INT, @IdParametar INT)
RETURNS DECIMAL(12,4)
WITH ENCRYPTION
AS BEGIN
    RETURN spec.fns_ProsecnaVrednostMerenja(@IdLokacija, @IdParametar);
END;
GO

--приказ критичних узорака за хитну теренску реакцију
CREATE OR ALTER VIEW api_iti.ALARM_KRITICNI_UZORCI
AS
SELECT * FROM spec.vw_KRITICNI_UZORCI;
GO


-- Евидентирање мерења
CREATE OR ALTER PROCEDURE api_iti.EvidentirajMerenje
    @idUzorak INT,
    @vrednost DECIMAL(12,4),
    @idParametar INT
    WITH ENCRYPTION
AS
BEGIN
    EXEC spec.upr_InsertMerenje @idUzorak, @vrednost, @idParametar;
END;
GO

-- Брисање погрешно унетог трошка
CREATE OR ALTER PROCEDURE api_iti.ObrisiTrosak
    @idTrosak INT
    WITH ENCRYPTION
AS
BEGIN
    EXEC spec.upr_DeleteTrosak @idTrosak;
END;
GO

-- Унос новог ангажовања члана тима на пројекту
CREATE OR ALTER PROCEDURE api_iti.UbaciAngazovanje
    @idProjekat   INT,
    @idClan       INT,
    @datumPocetka DATE,
    @uloga        NVARCHAR(100)
    WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = @idProjekat,
        @idClan       = @idClan,
        @datumPocetka = @datumPocetka,
        @uloga        = @uloga;
END;
GO

-- Унос новог трошка везаног за ангажовање
CREATE OR ALTER PROCEDURE api_iti.UbaciTrosak
    @idProjekat INT,
    @idClan     INT,
    @datum      DATE,
    @opis       NVARCHAR(100),
    @iznos      DECIMAL(18,2)
    WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    EXEC spec.upr_InsertTrosak
        @idProjekat = @idProjekat,
        @idClan     = @idClan,
        @datum      = @datum,
        @opis       = @opis,
        @iznos      = @iznos;
END;
GO


CREATE OR ALTER PROCEDURE api_iti.DajPregledTerenaKaoJSON
WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    SELECT (
        SELECT * FROM api_iti.PREGLED_TERENA
        FOR JSON PATH
    ) AS Result;
END;
GO


CREATE OR ALTER PROCEDURE api_iti.DajKriticneUzorkeKaoJSON
WITH ENCRYPTION
AS
BEGIN
    SET NOCOUNT ON;
    SELECT (
        SELECT * FROM api_iti.ALARM_KRITICNI_UZORCI
        FOR JSON PATH
    ) AS Result;
END;
GO

CREATE OR ALTER VIEW api_iti.PREGLED_LOKACIJA
WITH ENCRYPTION
AS
SELECT IdLokacija, Naziv, TipLokacije
FROM spec.vw_LOKACIJE_PREGLED;
GO

CREATE OR ALTER VIEW api_iti.PREGLED_PROJEKATA
WITH ENCRYPTION
AS
SELECT IdProjekat, Naziv, DatumOd
FROM spec.vw_PROJEKTI_PREGLED;
GO

CREATE OR ALTER VIEW api_iti.PREGLED_CLANOVA
WITH ENCRYPTION
AS
SELECT IdClan, ImePrezime, Vrsta
FROM spec.vw_CLANOVI_PREGLED;
GO
CREATE OR ALTER VIEW api_iti.PREGLED_UZORAKA
WITH ENCRYPTION
AS
SELECT IdUzorak, TipUzorka, VremePrikupljanja, Lokacija
FROM spec.vw_UZORCI_KOMPLET;
GO

CREATE OR ALTER VIEW api_iti.PREGLED_PARAMETARA
WITH ENCRYPTION
AS
SELECT IdParametar, Naziv, JedinicaMere
FROM spec.vw_PARAMETRI_PREGLED;
GO

PRINT N'Интерфејс за Институт (api_iti) је успешно креиран.';