/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   27_API_MN_Analitika.sql
**  ОПИС:       Јавни интерфејс за Министарство науке (МН).
**
**              Министарство користи систем искључиво за статистику и
**              финансијски надзор. Овај слој омогућава:
**                - Преглед статистике пројеката, локација и ангажовања
**                - Ажурирање буџета пројекта уз пословну валидацију (ФЗ-17)
**                - Ранг листе локација по узорцима, научницима и трошковима
**                - Детаље ангажовања по пројекту (ФЗ-24)
**
**              ГПС координате локација нису доступне кроз овај API (ФЗ-26).
**              Све операције делегирају на spec слој.
**              Директан приступ impl слоју није дозвољен.
**  УЛОГА:      DataProviderMN
**  АУТОР:      Уна Станковић
*/

USE [NaucnaEkspedicija];
GO


-- ===========================================================================
-- Омотачи за Министарство
-- ===========================================================================

-- Процедура за измену буџета
CREATE OR ALTER PROCEDURE api_mn.PromeniBudzetProjekta
    @idProjekat INT,
    @noviBudzet DECIMAL(18,2)
    WITH ENCRYPTION
AS
BEGIN
    EXEC spec.upr_PromeniBudzetProjekta @idProjekat, @noviBudzet;
END;
GO

-- ===========================================================================
-- ПОГЛЕДИ БЕЗ ГПС КООРДИНАТА (Заштита података ФЗ-26)
-- ===========================================================================

-- преглед локација
CREATE OR ALTER VIEW api_mn.LOKACIJE_STATISTIKA
WITH ENCRYPTION
AS
SELECT 
    IdLokacija,
    Naziv,
    TipLokacije,
    UkupanBrojUzoraka
FROM spec.vw_LOKACIJE_PREGLED;
GO

-- Преглед реализације пројеката (Користи поглед из spec слоја)
CREATE OR ALTER VIEW api_mn.PROJEKTI_STATISTIKA
WITH ENCRYPTION
AS
SELECT 
    Projekat,
    Budzet,
    Potroseno,
    PreostaloSredstava,
    ProcenatPotrosnje
FROM spec.vw_PROJEKTI_ALARM_BUDZET; -- Овај поглед смо дефинисали у фајлу 21
GO

-- Списак научника на пројектима
CREATE OR ALTER VIEW api_mn.TIMOVI_NA_PROJEKTIMA
WITH ENCRYPTION
AS
SELECT * FROM spec.vw_NAUCNICI_NA_PROJEKTIMA;
GO

-- Укупан трошак за финансијску контролу (ФЗ-16)
CREATE OR ALTER FUNCTION api_mn.UkupanTrosakProjekta(@IdProjekta INT)
RETURNS DECIMAL(18,2)
WITH ENCRYPTION
AS BEGIN
    RETURN spec.fns_UkupanTrosakProjekta(@IdProjekta);
END;
GO

--Број људи ангажованих на пројекту (ФЗ-19)
CREATE OR ALTER FUNCTION api_mn.BrojAngazovanihClanova(@IdProjekta INT)
RETURNS INT
WITH ENCRYPTION
AS BEGIN
    RETURN spec.fns_BrojAngazovanihClanova(@IdProjekta);
END;
GO

-- Министарство такође жели да види научни просек за извештаје
CREATE OR ALTER FUNCTION api_mn.ProsecnaVrednost(@IdLokacija INT, @IdParametar INT)
RETURNS DECIMAL(12,4)
WITH ENCRYPTION
AS BEGIN
    RETURN spec.fns_ProsecnaVrednostMerenja(@IdLokacija, @IdParametar);
END;
GO

-- Јавни поглед за Министарство (ФЗ-22)
CREATE OR ALTER VIEW api_mn.PREGLED_OPREME_PO_PROJEKTIMA
WITH ENCRYPTION
AS
SELECT 
    Logisticar,
    ZaduzenaOprema,
    Projekat
FROM spec.vw_LOGISTIKA_I_OPREMA;
GO

-- ФЗ-20: Ранг листе (i, ii, iii)
CREATE OR ALTER VIEW api_mn.TOP3_LOKACIJE_UZORCI WITH ENCRYPTION AS SELECT * FROM spec.vw_TOP3_LOKACIJE_UZORCI;
GO
CREATE OR ALTER VIEW api_mn.TOP3_LOKACIJE_NAUCNICI WITH ENCRYPTION AS SELECT * FROM spec.vw_TOP3_LOKACIJE_NAUCNICI;
GO
CREATE OR ALTER VIEW api_mn.TOP3_LOKACIJE_TROSKOVI WITH ENCRYPTION AS SELECT * FROM spec.vw_TOP3_LOKACIJE_TROSKOVI;
GO


-- Министарство користи исти извор као  и Институт, али ми им овде сакривамо ГПС (ФЗ-26)
CREATE OR ALTER VIEW api_mn.STATISTIKA_UZORAKA
WITH ENCRYPTION
AS
SELECT 
    IdUzorak, TipUzorka, Lokacija, VremePrikupljanja
FROM spec.vw_UZORCI_KOMPLET; 
GO

--детаљи анагжовања , само читљиви подаци без ид-ева
CREATE OR ALTER VIEW api_mn.ANGAZOVANJE_DETALJI
WITH ENCRYPTION
AS
SELECT
    Projekat,
    ClanTima,
    Vrsta,
    Uloga,
    DatumPocetka,
    BrojUzoraka,
    UkupanTrosak
FROM spec.vw_ANGAZOVANJE_DETALJI;
GO

CREATE OR ALTER VIEW api_mn.PREGLED_PROJEKATA
WITH ENCRYPTION
AS
SELECT IdProjekat, Naziv, DatumOd
FROM spec.vw_PROJEKTI_PREGLED;
GO

PRINT N'Интерфејс за Министарство (api_mn) је успешно креиран.';