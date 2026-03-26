/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   17_Funkcije_Spec.sql
**  ОПИС:       Скаларне функције и процедуре у схеми [spec].
**              Функције реализују прорачуне из ФЗ-16, ФЗ-18 и ФЗ-19.
**              Процедуре су оркестратори — делегирају валидацију
**              на приватне impl процедуре и читају поруке из
**              централизованог каталога impl.tblErrorCatalog.
**
**
**              СКАЛАРНЕ ФУНКЦИЈЕ:
**               1. spec.fns_UkupanTrosakProjekta
**               2. spec.fns_ProsecnaVrednostMerenja
**               3. spec.fns_BrojAngazovanihClanova
**               4. spec.fns_BrojUzorakaLokacije
**               5. spec.fns_UzorakKaoJSON
**
**              СКЛАДИШТЕНЕ ПРОЦЕДУРЕ:
**              6.  spec.upr_InsertUzorak
**              7.  spec.upr_InsertMerenje
**              8.  spec.upr_DeleteTrosak
**              9.  spec.upr_PromeniBudzetProjekta
**              10. spec.upr_InsertTrosak
**              11. spec.upr_InsertAngazovanje
**
**
**
**  АУТОР:      Уна Станковић
*/

USE [NaucnaEkspedicija];
GO

-- ===========================================================================
-- 1. spec.fns_UkupanTrosakProjekta (ФЗ-16, НЗ-6)
-- ===========================================================================
CREATE OR ALTER FUNCTION spec.fns_UkupanTrosakProjekta (@idProjekat INT)
RETURNS DECIMAL(18,2)
WITH ENCRYPTION --како други слојеви не би видели код функције
AS
BEGIN
    DECLARE @suma DECIMAL(18,2);

    SELECT @suma = SUM(tr.Iznos)
    FROM impl.vwTrosak tr
    JOIN impl.vwAngazovanje an
        ON tr.IdProjekat = an.IdProjekat
       AND tr.IdClan     = an.IdClan
    WHERE an.IdProjekat = @idProjekat;

    RETURN @suma;
END;
GO

-- ===========================================================================
-- 2. spec.fns_ProsecnaVrednostMerenja (ФЗ-18, НЗ-7)
-- ===========================================================================
CREATE OR ALTER FUNCTION spec.fns_ProsecnaVrednostMerenja (
    @idLokacija  INT,
    @idParametar INT
)
RETURNS DECIMAL(12,4)
WITH ENCRYPTION
AS
BEGIN
    DECLARE @prosek DECIMAL(12,4);

    SELECT @prosek = AVG(m.Vrednost)
    FROM impl.vwMerenje m
    JOIN impl.vwUzorak u ON m.IdUzorak = u.IdUzorak
    WHERE u.IdLokacija   = @idLokacija
      AND m.IdParametar  = @idParametar;

    RETURN @prosek;
END;
GO

-- ===========================================================================
-- 3. spec.fns_BrojAngazovanihClanova (ФЗ-19, НЗ-8)
-- ===========================================================================
CREATE OR ALTER FUNCTION spec.fns_BrojAngazovanihClanova (@idProjekat INT)
RETURNS INT
WITH ENCRYPTION
AS
BEGIN
    DECLARE @broj INT;

    SELECT @broj = COUNT(IdClan)
    FROM impl.vwAngazovanje
    WHERE IdProjekat = @idProjekat;

    IF @broj = 0 SET @broj = NULL;

    RETURN @broj;
END;
GO

-- ===========================================================================
-- 4. spec.fns_BrojUzorakaLokacije
-- ===========================================================================
CREATE OR ALTER FUNCTION spec.fns_BrojUzorakaLokacije (@idLokacija INT)
RETURNS INT
WITH ENCRYPTION
AS
BEGIN
    DECLARE @rezultat INT;

    SELECT @rezultat = ISNULL(UkupanBrojUzoraka, 0)
    FROM impl.vwLokacija
    WHERE IdLokacija = @idLokacija;

    RETURN @rezultat;
END;
GO

-- ===========================================================================
-- 5. spec.fns_UzorakKaoJSON
-- ===========================================================================
CREATE OR ALTER FUNCTION spec.fns_UzorakKaoJSON (@idUzorak INT)
RETURNS NVARCHAR(MAX)  --променљиве дужине стринг
WITH ENCRYPTION
AS
BEGIN
    DECLARE @json NVARCHAR(MAX);

    SELECT @json = (
        SELECT
        p.Naziv,
            u.IdUzorak,
            u.TipUzorka,
            u.VremePrikupljanja,
            u.IdClan,
            u.IdProjekat,
            
            (
                SELECT m.RB, m.Vrednost, p.Naziv AS Parametar, p.JedinicaMere
                FROM impl.vwMerenje    m
                JOIN impl.vwParametar  p ON p.IdParametar = m.IdParametar
                WHERE m.IdUzorak = u.IdUzorak
                FOR JSON PATH
            ) AS Merenja
        FROM impl.vwUzorak u
        JOIN impl.vwAngazovanje a ON u.IdClan = a.IdClan
                                 AND u.IdProjekat = a.IdProjekat
        JOIN impl.vwProjekat    p ON p.IdProjekat = u.IdProjekat
        WHERE u.IdUzorak = @idUzorak
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    );

    RETURN @json;
END;
GO

-- ===========================================================================
-- 6. spec.upr_InsertUzorak  [РЕФАКТОРИСАНА ВЕРЗИЈА]
--    Оркестратор — делегира на impl помоћне процедуре.
--    Вредносна огр. ВАН трансакције, структурна УНУТАР.
-- док је трансакција отворена SQL закључава све што она користи, за вредносна ограничења нема потребе за тим 
-- јер се само проверавају улазни параметри
-- док структурна ограничења читају табелу
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_InsertUzorak
    @tipUzorka  NVARCHAR(50),
    @idLokacija INT,
    @idProjekat INT,
    @idClan     INT
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

    DECLARE @trenutak DATETIME2 = GETDATE();

    EXEC impl.uprValidateUzorakValues
        @tipUzorka  = @tipUzorka,
        @callerName = @procName;

    BEGIN TRY
        BEGIN TRANSACTION;

            EXEC impl.uprCheckUzorakConstraints
                @idClan     = @idClan,
                @idProjekat = @idProjekat,
                @idLokacija = @idLokacija,
                @trenutak   = @trenutak,
                @callerName = @procName;

            INSERT INTO impl.tblUzorak
                (TipUzorka, VremePrikupljanja, IdLokacija, IdProjekat, IdClan)
            VALUES
                (@tipUzorka, @trenutak, @idLokacija, @idProjekat, @idClan);

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9001 NVARCHAR(400);
                DECLARE @cod9001 INT;
                SELECT @cod9001 = SqlThrowCode, @msg9001 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9001;
                THROW @cod9001, @msg9001, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

-- ===========================================================================
-- 7. spec.upr_InsertMerenje  [РЕФАКТОРИСАНА ВЕРЗИЈА]
--    RБ се аутоматски генерише — не прима се као параметар.
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_InsertMerenje
    @idUzorak    INT,
    @vrednost    DECIMAL(12,4),
    @idParametar INT
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

    DECLARE @rb INT;
    SELECT @rb = ISNULL(MAX(RB), 0) + 1
    FROM impl.tblMerenje
    WHERE IdUzorak = @idUzorak;

    EXEC impl.uprValidateMerenjeValues
        @vrednost   = @vrednost,
        @callerName = @procName;

    EXEC impl.uprCheckMerenjeConstraints
        @idUzorak    = @idUzorak,
        @idParametar = @idParametar,
        @callerName  = @procName;

    BEGIN TRY
        BEGIN TRANSACTION;

            INSERT INTO impl.tblMerenje
                (IdUzorak, RB, Vrednost, IdParametar)
            VALUES
                (@idUzorak, @rb, @vrednost, @idParametar);

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9002 NVARCHAR(400);
                DECLARE @cod9002 INT;
                SELECT @cod9002 = SqlThrowCode, @msg9002 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9002;
                THROW @cod9002, @msg9002, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

-- ===========================================================================
-- 8. spec.upr_DeleteTrosak  [РЕФАКТОРИСАНА ВЕРЗИЈА]
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_DeleteTrosak
    @idTrosak INT
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

    BEGIN TRY
        BEGIN TRANSACTION;

            EXEC impl.uprCheckTrosakConstraints
                @idTrosak   = @idTrosak,
                @callerName = @procName;

            DELETE FROM impl.tblTrosak
            WHERE IdTrosak = @idTrosak;

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9003 NVARCHAR(400);
                DECLARE @cod9003 INT;
                SELECT @cod9003 = SqlThrowCode, @msg9003 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9003;
                THROW @cod9003, @msg9003, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

-- ===========================================================================
-- 9. spec.upr_PromeniBudzetProjekta  [РЕФАКТОРИСАНА ВЕРЗИЈА]
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_PromeniBudzetProjekta
    @idProjekat INT,
    @noviBudzet DECIMAL(18,2)
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

    EXEC impl.uprValidateBudzetValues
        @noviBudzet = @noviBudzet,
        @callerName = @procName;

    BEGIN TRY
        BEGIN TRANSACTION;

            EXEC impl.uprCheckBudzetConstraints
                @idProjekat = @idProjekat,
                @noviBudzet = @noviBudzet,
                @callerName = @procName;

            UPDATE impl.tblProjekat
            SET Budzet = @noviBudzet
            WHERE IdProjekat = @idProjekat;

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9004 NVARCHAR(400);
                DECLARE @cod9004 INT;
                SELECT @cod9004 = SqlThrowCode, @msg9004 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9004;
                THROW @cod9004, @msg9004, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

-- ===========================================================================
-- 10. spec.upr_InsertTrosak  [РЕФАКТОРИСАНА ВЕРЗИЈА]
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_InsertTrosak
    @idProjekat INT,
    @idClan     INT,
    @datum      DATE,
    @opis       NVARCHAR(100),
    @iznos      DECIMAL(18,2)
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

     EXEC impl.uprCheckTrosakDatumConstraints
            @idProjekat  = @idProjekat,
            @idClan      = @idClan,
            @datumTroska = @datum,
            @callerName  = @procName;

    BEGIN TRY
        BEGIN TRANSACTION;

            INSERT INTO impl.tblTrosak
                (IdProjekat, IdClan, Datum, Opis, Iznos)
            VALUES
                (@idProjekat, @idClan, @datum, @opis, @iznos);

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9005 NVARCHAR(400);
                DECLARE @cod9005 INT;
                SELECT @cod9005 = SqlThrowCode, @msg9005 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9005;
                THROW @cod9005, @msg9005, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

-- ===========================================================================
-- 11. spec.upr_InsertAngazovanje  [РЕФАКТОРИСАНА ВЕРЗИЈА]
-- ===========================================================================
CREATE OR ALTER PROCEDURE spec.upr_InsertAngazovanje
    @idProjekat   INT,
    @idClan       INT,
    @datumPocetka DATE,
    @uloga        NVARCHAR(100)
WITH ENCRYPTION
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @procName NVARCHAR(256) =
        QUOTENAME(OBJECT_SCHEMA_NAME(@@PROCID)) + N'.' +
        QUOTENAME(OBJECT_NAME(@@PROCID));

    EXEC impl.uprValidateAngazovanjeValues
        @datumPocetka = @datumPocetka,
        @uloga        = @uloga,
        @callerName   = @procName;

    EXEC impl.uprCheckAngazovanjeConstraints
        @idProjekat   = @idProjekat,
        @idClan       = @idClan,
        @datumPocetka = @datumPocetka,
        @callerName   = @procName;

    BEGIN TRY
        BEGIN TRANSACTION;

            INSERT INTO impl.tblAngazovanje
                (IdProjekat, IdClan, DatumPocetka, Uloga)
            VALUES
                (@idProjekat, @idClan, @datumPocetka, @uloga);

            IF @@ROWCOUNT <> 1
            BEGIN
                DECLARE @msg9006 NVARCHAR(400);
                DECLARE @cod9006 INT;
                SELECT @cod9006 = SqlThrowCode, @msg9006 = ErrorMessage
                FROM impl.tblErrorCatalog WHERE ErrorCode = 9006;
                THROW @cod9006, @msg9006, 1;
            END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        DECLARE @errNumber  INT           = ERROR_NUMBER();
        DECLARE @errMessage NVARCHAR(400) = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        EXEC impl.uprLogError
            @ErrorNumber   = @errNumber,
            @ErrorMessage  = @errMessage,
            @ProcedureName = @procName;
        THROW;
    END CATCH
END;
GO

PRINT N'Функције и процедуре у схеми [spec] су успешно креиране.';