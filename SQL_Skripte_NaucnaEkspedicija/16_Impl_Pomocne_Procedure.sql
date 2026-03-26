/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   16_Impl_Pomocne_Procedure.sql
**  ОПИС:       Приватне помоћне процедуре у схеми [impl].
**              Примењен принцип јединствене одговорности (SRP).
**              Поруке грешака се читају из централизованог
**              каталога impl.tblErrorCatalog — нема
**              хардкодованих порука ни бројева у процедурама.
**
**              Креирају се следеће процедуре:
**                (1)  impl.uprLogError
**                (2)  impl.uprValidateUzorakValues
**                (3)  impl.uprCheckUzorakConstraints
**                (4)  impl.uprValidateMerenjeValues
**                (5)  impl.uprCheckMerenjeConstraints
**                (6)  impl.uprValidateBudzetValues
**                (7)  impl.uprCheckBudzetConstraints
**                (8)  impl.uprCheckTrosakConstraints
**                (9)  impl.uprValidateAngazovanjeValues
**                (10) impl.uprCheckAngazovanjeConstraints
**                (11) impl.uprCheckTrosakDatumConstraints
**
**              Напомене о архитектури:
**                (а) Све процедуре су приватне — impl слој
**                (б) ERROR_NUMBER() и ERROR_MESSAGE() важе
**                    само унутар CATCH блока у ком су настале
**                (в) @CallerName — у лог се уписује назив
**                    оркестраторске процедуре, не помоћне
**                (г) Образац читања из каталога:
**                    SELECT @ErrCode, @SqlCode, @Msg
**                    FROM impl.tblErrorCatalog
**                    WHERE ErrorCode = XXXX;
**                (д) UPDLOCK хинт у структурним провeрама —
**                    спречава race condition при истовременим
**                    изменама родитељских редова
**  АУТОР:      Уна Станковић
*/

USE [NaucnaEkspedicija];
GO

CREATE OR ALTER PROCEDURE impl.uprLogError
    @ErrorNumber   INT,
    @ErrorMessage  NVARCHAR(400),
    @ProcedureName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO impl.tblErrorLog (ErrorNumber, ErrorMessage, ProcedureName)
    VALUES (@ErrorNumber, @ErrorMessage, @ProcedureName);
END;
GO

-- =====================================================
-- 2. impl.uprValidateUzorakValues
--    Вредносна ограничења ентитета УЗОРАК.
--    ErrorCode 1001: ТипУзорка из дозвољеног скупа
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprValidateUzorakValues
    @tipUzorka  NVARCHAR(50),
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF @tipUzorka IS NULL OR @tipUzorka NOT IN (
        N'Вода', N'Земљиште', N'Ваздух', N'Биљни материјал', N'Минерал'
    )
    BEGIN
        SELECT @ErrCode = ErrorCode,
               @SqlCode = SqlThrowCode,
               @Msg     = ErrorMessage
        FROM impl.tblErrorCatalog
        WHERE ErrorCode = 1001;

        EXEC impl.uprLogError
            @ErrorNumber   = @ErrCode,
            @ErrorMessage  = @Msg,
            @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 3. impl.uprCheckUzorakConstraints
--    Структурна ограничења ентитета УЗОРАК.
--    ErrorCode 2001: само научник може узорковати
--    ErrorCode 2002: научник није ангажован
--    ErrorCode 2003: хронолошки интегритет
--    ErrorCode 2005: локација не постоји
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckUzorakConstraints
    @idClan     INT,
    @idProjekat INT,
    @idLokacija INT,
    @trenutak   DATETIME2,
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF NOT EXISTS (
        SELECT 1 FROM impl.tblClanTima
        WHERE IdClan = @idClan AND Vrsta = N'Научник'
    )
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 2001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    DECLARE @datumPocetka DATE;
    SELECT @datumPocetka = DatumPocetka
    FROM impl.tblAngazovanje WITH (UPDLOCK)
    WHERE IdProjekat = @idProjekat AND IdClan = @idClan;

    IF @datumPocetka IS NULL
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 2002;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF CAST(@trenutak AS DATE) < @datumPocetka
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 2003;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF NOT EXISTS (
        SELECT 1 FROM impl.tblLokacija
        WHERE IdLokacija = @idLokacija
    )
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 2005;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 4. impl.uprValidateMerenjeValues
--    Вредносна ограничења ентитета МЕРЕЊЕ.
--    ErrorCode 3001: вредност мора бити > 0
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprValidateMerenjeValues
    @vrednost   DECIMAL(12,4),
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF @vrednost IS NULL OR @vrednost <= 0
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 3001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 5. impl.uprCheckMerenjeConstraints
--    Структурна ограничења ентитета МЕРЕЊЕ.
--    ErrorCode 4001: узорак мора постојати
--    ErrorCode 4002: параметар мора постојати
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckMerenjeConstraints
    @idUzorak    INT,
    @idParametar INT,
    @callerName  NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF NOT EXISTS (SELECT 1 FROM impl.tblUzorak WHERE IdUzorak = @idUzorak)
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 4001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF NOT EXISTS (SELECT 1 FROM impl.tblParametar WHERE IdParametar = @idParametar)
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 4002;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 6. impl.uprValidateBudzetValues
--    Вредносна ограничења при ажурирању буџета.
--    ErrorCode 5001: буџет мора бити > 0
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprValidateBudzetValues
    @noviBudzet DECIMAL(18,2),
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF @noviBudzet IS NULL OR @noviBudzet <= 0
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 5001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 7. impl.uprCheckBudzetConstraints
--    Структурна ограничења при ажурирању буџета.
--    ErrorCode 6001: пројекат мора постојати
--    ErrorCode 6002: буџет не сме бити мањи од трошкова
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckBudzetConstraints
    @idProjekat INT,
    @noviBudzet DECIMAL(18,2),
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    DECLARE @potroseno DECIMAL(18,2);
    SELECT @potroseno = UkupanTrosak
    FROM impl.tblProjekat WITH (UPDLOCK)
    WHERE IdProjekat = @idProjekat;

    IF @potroseno IS NULL AND NOT EXISTS (
        SELECT 1 FROM impl.tblProjekat WHERE IdProjekat = @idProjekat
    )
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 6001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF @noviBudzet < ISNULL(@potroseno, 0)
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 6002;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 8. impl.uprCheckTrosakConstraints
--    Структурна ограничења при брисању трошка.
--    ErrorCode 8003: трошак мора постојати
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckTrosakConstraints
    @idTrosak   INT,
    @callerName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF NOT EXISTS (SELECT 1 FROM impl.tblTrosak WHERE IdTrosak = @idTrosak)
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 8003;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 9. impl.uprValidateAngazovanjeValues
--    Вредносна ограничења ентитета АНГАЖОВАЊЕ.
--    ErrorCode 7001: датум не сме бити NULL
--    ErrorCode 7002: улога — формат назива
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprValidateAngazovanjeValues
    @datumPocetka DATE,
    @uloga        NVARCHAR(100),
    @callerName   NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    IF @datumPocetka IS NULL
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF @uloga IS NULL OR LEN(@uloga) < 2
        OR @uloga NOT LIKE N'[А-Ш]%'
        OR @uloga LIKE N'%[0-9]%'
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7002;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 10. impl.uprCheckAngazovanjeConstraints
--     Структурна ограничења ентитета АНГАЖОВАЊЕ.
--     ErrorCode 7003: пројекат мора постојати
--     ErrorCode 7004: члан мора постојати
--     ErrorCode 7005: хронолошки интегритет
--     ErrorCode 7006: члан већ ангажован
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckAngazovanjeConstraints
    @idProjekat   INT,
    @idClan       INT,
    @datumPocetka DATE,
    @callerName   NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    DECLARE @datumOdProjekta DATE;
    SELECT @datumOdProjekta = DatumOd
    FROM impl.tblProjekat WITH (UPDLOCK)
    WHERE IdProjekat = @idProjekat;

    IF @datumOdProjekta IS NULL
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7003;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF NOT EXISTS (SELECT 1 FROM impl.tblClanTima WHERE IdClan = @idClan)
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7004;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF @datumPocetka < @datumOdProjekta
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7005;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF EXISTS (
        SELECT 1 FROM impl.tblAngazovanje
        WHERE IdProjekat = @idProjekat AND IdClan = @idClan
    )
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 7006;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

-- =====================================================
-- 11. impl.uprCheckTrosakDatumConstraints
--     Структурна ограничења при уносу трошка.
--     ErrorCode 8001: ангажовање мора постојати
--     ErrorCode 8002: хронолошки интегритет
-- =====================================================
CREATE OR ALTER PROCEDURE impl.uprCheckTrosakDatumConstraints
    @idProjekat  INT,
    @idClan      INT,
    @datumTroska DATE,
    @callerName  NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg     NVARCHAR(400);
    DECLARE @ErrCode INT;
    DECLARE @SqlCode INT;

    DECLARE @datumPocetkaAngazovanja DATE;
    SELECT @datumPocetkaAngazovanja = DatumPocetka
    FROM impl.tblAngazovanje WITH (UPDLOCK)
    WHERE IdProjekat = @idProjekat AND IdClan = @idClan;

    IF @datumPocetkaAngazovanja IS NULL
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 8001;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END

    IF @datumTroska < @datumPocetkaAngazovanja
    BEGIN
        SELECT @ErrCode = ErrorCode, @SqlCode = SqlThrowCode, @Msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 8002;
        EXEC impl.uprLogError @ErrorNumber = @ErrCode, @ErrorMessage = @Msg, @ProcedureName = @callerName;
        THROW @SqlCode, @Msg, 1;
    END
END;
GO

PRINT N'Приватне помоћне процедуре у схеми [impl] су успешно креиране.';