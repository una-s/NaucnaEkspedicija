/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   19_Trigeri_Impl.sql
**  ОПИС:       Креирање тригера у схеми [impl].
**              Аутоматско ажурирање изведених вредности,
**              контрола буџета и заштита шифарника.
**
**              Примењена унапређења:
**                (а) SET XACT_ABORT ON
**                (б) Поруке из impl.tblErrorCatalog
**                (в) Fallback вредности ако каталог није попуњен
**                (г) TRIGGER_NESTLEVEL() за разликовање
**                    директних и легитимних ажурирања (колико дубоко смо у ланцу тригера)
**
**              Креирају се тригери:
**                (1) impl.trgAzurirajUkupanTrosak
**                (2) impl.trgAzurirajBrojUzoraka
**                (3) impl.trgZabranaMenjanjaUkupnogTroska
**                (4) impl.trgZabranaMenjanjaBrojUzoraka
**                (5) impl.trgZabranaMenjanjaParametra
**                (6) impl.trgDeleteAngazovanje
**                (7) impl.trgDeleteProjekat
**                (8) impl.trgDeleteUzorak
**                (9) impl.trgDeleteClanTima
**                (10)impl.trgDeleteLokacija
**                (11) impl.trgDeleteNaucnik
**                (12) impl.trgDeleteLogisticar
**                (13) impl.trgUpdateDatumProjekta
**                (14) impl.trgUpdateBudzetProjekta
**                (15) impl.trgProveriVrstuNaucnik
**                (16) impl.trgProveriVrstuLogisticar
**                (17) impl.trgProveriDatumAngazovanja
**                (18) impl.trgUpdateUzorak
**                (19) impl.trgZabranaPromeneRB
**                (20) impl.trgZabaranaMenjanjaDatumaTroska
**                (21) impl.trgUpdateVrstaClanTima
**  АУТОР:      Уна Станковић
*/

USE [NaucnaEkspedicija];
GO

-- ===========================================================================
-- 1. impl.trgAzurirajUkupanTrosak
--    Ажурира израчунату колону UkupanTrosak на пројекту
--    и проверава да буџет није прекорачен (ФЗ-17, Огр-13).
--    Активира се при INSERT, UPDATE и DELETE у tblTrosak.
--
--    Напомена о ланцу тригера:
--    Овај тригер ажурира tblProjekat, што активира
--    trgZabranaMenjanjaUkupnogTroska. Тај тригер користи
--    TRIGGER_NESTLEVEL() = 1 да разликује директан позив
--    од легитимног ажурирања из овог тригера:
--      - Ниво 1 = директан UPDATE од корисника → забрани
--      - Ниво 2 = UPDATE из овог тригера → дозволи
--    Захваљујући томе, овај тригер може нормално да
--    ажурира tblProjekat без да буде одбијен.
--    Порука за буџет се чита из централизованог каталога
--    ErrorCode 0001.
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgAzurirajUkupanTrosak
ON impl.tblTrosak
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    -- -----------------------------------------------
    -- Привремена табела која постоји само
    -- током извршавања тригера.
    -- -----------------------------------------------
    DECLARE @projektiZaAzuriranje TABLE (IdProjekat INT);
    INSERT INTO @projektiZaAzuriranje (IdProjekat)
        SELECT IdProjekat FROM inserted
        UNION
        SELECT IdProjekat FROM deleted;

    -- -----------------------------------------------
    -- INNER JOIN враћа само пројекте који постоје
    -- у обе табеле — само погођене пројекте.
    -- Позивамо функцију која рачуна суму свих трошкова
    -- за сваки пројекат (ФЗ-16).
    -- -----------------------------------------------
    UPDATE p
    SET p.UkupanTrosak = spec.fns_UkupanTrosakProjekta(p.IdProjekat)
    FROM impl.tblProjekat p
    INNER JOIN @projektiZaAzuriranje pza
        ON p.IdProjekat = pza.IdProjekat;

    -- -----------------------------------------------
    -- Пословно правило: буџет не сме бити прекорачен
    -- (ФЗ-17, Огр-13, ВПИ: ProjekatBudzetKontrola).
    -- Порука се чита из каталога ErrorCode 0001.
    -- Fallback вредност ако каталог није попуњен.
    -- -----------------------------------------------
    IF EXISTS (
        SELECT 1 FROM impl.tblProjekat
        WHERE UkupanTrosak > Budzet
    )
    BEGIN
        DECLARE @msg0001 NVARCHAR(400);
        DECLARE @cod0001 INT;

        SELECT @cod0001 = SqlThrowCode,
               @msg0001 = ErrorMessage
        FROM impl.tblErrorCatalog
        WHERE ErrorCode = 0001;

        SET @cod0001 = ISNULL(@cod0001, 50001);
        SET @msg0001 = ISNULL(@msg0001,
            N'Укупни трошкови не смеју премашити буџет пројекта.');

        ROLLBACK TRANSACTION;
        THROW @cod0001, @msg0001, 1;
    END
END;
GO
-- ===========================================================================
-- 2. impl.trgAzurirajBrojUzoraka
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgAzurirajBrojUzoraka
ON impl.tblUzorak
AFTER INSERT, DELETE, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    UPDATE l
    SET l.UkupanBrojUzoraka = (
        SELECT COUNT(*)
        FROM impl.tblUzorak u
        WHERE u.IdLokacija = l.IdLokacija
    )
    FROM impl.tblLokacija l
    WHERE l.IdLokacija IN ( --листа локација које треба ажурирати
        SELECT IdLokacija FROM inserted
        UNION
        SELECT IdLokacija FROM deleted
    );

    UPDATE impl.tblLokacija
    SET UkupanBrojUzoraka = NULL
    WHERE UkupanBrojUzoraka = 0;
END;
GO

-- ===========================================================================
-- 3. impl.trgZabranaMenjanjaUkupnogTroska
--    TRIGGER_NESTLEVEL() = 1 значи директан позив.
--    Легитимно ажурирање долази из тригера на нивоу 2+.
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgZabranaMenjanjaUkupnogTroska
ON impl.tblProjekat
AFTER INSERT, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    -- Забрањујемо само ако је UkupanTrosak постављен
    -- на конкретну вредност (није NULL).
    -- NULL је дозвољен — то је подразумевано стање.
    -- TRIGGER_NESTLEVEL() = 1 → директан позив → забрани
    -- TRIGGER_NESTLEVEL() = 2 → позив из тригера → дозволи
    IF UPDATE(UkupanTrosak)
       AND TRIGGER_NESTLEVEL() = 1
       AND EXISTS (
           SELECT 1 FROM inserted
           WHERE UkupanTrosak IS NOT NULL
       )
    BEGIN
        DECLARE @msg0002 NVARCHAR(400);
        DECLARE @cod0002 INT;

        SELECT @cod0002 = SqlThrowCode,
               @msg0002 = ErrorMessage
        FROM impl.tblErrorCatalog
        WHERE ErrorCode = 0002;

        SET @cod0002 = ISNULL(@cod0002, 50040);
        SET @msg0002 = ISNULL(@msg0002,
            N'Није дозвољено непосредно мењање укупног трошка пројекта.');

        ROLLBACK TRANSACTION;
        THROW @cod0002, @msg0002, 1;
    END
END;
GO
-- ===========================================================================
-- 4. impl.trgZabranaMenjanjaBrojUzoraka
--    TRIGGER_NESTLEVEL() = 1 значи директан позив.
--    Легитимно ажурирање долази из тригера на нивоу 2+.
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgZabranaMenjanjaBrojUzoraka
ON impl.tblLokacija
AFTER INSERT, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(UkupanBrojUzoraka) AND TRIGGER_NESTLEVEL() = 1
    AND EXISTS (
           SELECT 1 FROM inserted
           WHERE UkupanBrojUzoraka IS NOT NULL
       )
    BEGIN
        DECLARE @msg0003 NVARCHAR(400);
        DECLARE @cod0003 INT;

        SELECT @cod0003 = SqlThrowCode,
               @msg0003 = ErrorMessage
        FROM impl.tblErrorCatalog
        WHERE ErrorCode = 0003;

        SET @cod0003 = ISNULL(@cod0003, 50041);
        SET @msg0003 = ISNULL(@msg0003,
            N'Није дозвољено непосредно мењање укупног броја узорака на локацији.');

        ROLLBACK TRANSACTION;
        THROW @cod0003, @msg0003, 1;
    END
END;
GO

-- ===========================================================================
-- 5. impl.trgZabranaMenjanjaParametra
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgZabranaMenjanjaParametra
ON impl.tblParametar
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    -- Подразумевана порука за UPDATE и DELETE без мерења
    SELECT @cod = SqlThrowCode, @msg = ErrorMessage
    FROM impl.tblErrorCatalog WHERE ErrorCode = 0004;

    SET @cod = ISNULL(@cod, 50042);
    SET @msg = ISNULL(@msg,
        N'Није дозвољена измена или брисање дефинисаних научних параметара.');

    -- Само за DELETE са постојећим мерењима мењамо порукy
    IF NOT EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (
           SELECT 1 FROM impl.tblMerenje m
           JOIN deleted d ON m.IdParametar = d.IdParametar
       )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0005;

        SET @cod = ISNULL(@cod, 50043);
        SET @msg = ISNULL(@msg,
            N'Није могуће обрисати ПАРАМЕТАР јер постоје МЕРЕЊА која су за њега везана.');
    END

    DECLARE @msgFinal NVARCHAR(400) = @msg;
    DECLARE @codFinal INT           = @cod;
    THROW @codFinal, @msgFinal, 1;
END;
GO

-- ===========================================================================
-- 6. impl.trgDeleteAngazovanje
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteAngazovanje
ON impl.tblAngazovanje
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    IF EXISTS (
        SELECT 1 FROM impl.tblTrosak t
        JOIN deleted d ON t.IdProjekat = d.IdProjekat
                      AND t.IdClan     = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0014;
        SET @cod = ISNULL(@cod, 50047);
        SET @msg = ISNULL(@msg, N'Брисањем АНГАЖОВАЊА биће обрисани сви повезани ТРОШКОВИ.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteAngazovanje]';
    END

    IF EXISTS (
        SELECT 1 FROM impl.tblUzorak u
        JOIN deleted d ON u.IdProjekat = d.IdProjekat
                      AND u.IdClan     = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0015;
        SET @cod = ISNULL(@cod, 50048);
        SET @msg = ISNULL(@msg, N'Брисањем АНГАЖОВАЊА биће обрисани сви повезани УЗОРЦИ.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteAngazovanje]';
    END

    DELETE m
    FROM impl.tblMerenje m
    JOIN impl.tblUzorak u ON m.IdUzorak = u.IdUzorak
    JOIN deleted d ON u.IdProjekat = d.IdProjekat
                  AND u.IdClan     = d.IdClan;

    DELETE u
    FROM impl.tblUzorak u
    JOIN deleted d ON u.IdProjekat = d.IdProjekat
                  AND u.IdClan     = d.IdClan;

    DELETE t
    FROM impl.tblTrosak t
    JOIN deleted d ON t.IdProjekat = d.IdProjekat
                  AND t.IdClan     = d.IdClan;

    DELETE a
    FROM impl.tblAngazovanje a
    JOIN deleted d ON a.IdProjekat = d.IdProjekat
                  AND a.IdClan     = d.IdClan;
END;
GO

-- ===========================================================================
-- 7. impl.trgDeleteProjekat
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteProjekat
ON impl.tblProjekat
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    IF EXISTS (
        SELECT 1 FROM impl.tblAngazovanje a
        JOIN deleted d ON a.IdProjekat = d.IdProjekat
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0013;
        SET @cod = ISNULL(@cod, 50046);
        SET @msg = ISNULL(@msg,
            N'Није могуће обрисати ПРОЈЕКАТ јер постоје АНГАЖОВАЊА која су за њега везана.');

        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteProjekat]';

        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END

    
    DELETE p
    FROM impl.tblProjekat p
    JOIN deleted d ON p.IdProjekat = d.IdProjekat;
END;
GO

-- ===========================================================================
-- 8. impl.trgDeleteUzorak
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteUzorak
ON impl.tblUzorak
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    IF EXISTS (
        SELECT 1 FROM impl.tblMerenje m
        JOIN deleted d ON m.IdUzorak = d.IdUzorak
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0016;
        SET @cod = ISNULL(@cod, 50049);
        SET @msg = ISNULL(@msg,
            N'Брисањем УЗОРКА биће обрисана и сва МЕРЕЊА тог узорка.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteUzorak]';
    END

    DELETE m FROM impl.tblMerenje m
    JOIN deleted d ON m.IdUzorak = d.IdUzorak;

    DELETE u FROM impl.tblUzorak u
    JOIN deleted d ON u.IdUzorak = d.IdUzorak;
END;
GO
-- ===========================================================================
-- 9. impl.trgDeleteClanTima
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteClanTima
ON impl.tblClanTima
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    -- Провера: члан има ангажовања → одбијамо брисање
    IF EXISTS (
        SELECT 1 FROM impl.tblAngazovanje a
        JOIN deleted d ON a.IdClan = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0010;
        SET @cod = ISNULL(@cod, 50043);
        SET @msg = ISNULL(@msg,
            N'Није могуће обрисати ЧЛАНА ТИМА јер постоје његова АНГАЖОВАЊА.');
        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END

    -- Упозорење да ће специјализација бити обрисана
    IF EXISTS (
        SELECT 1 FROM impl.tblNaucnik n
        JOIN deleted d ON n.IdClan = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0011;
        SET @cod = ISNULL(@cod, 50044);
        SET @msg = ISNULL(@msg,
            N'Брисањем ЧЛАНА ТИМА биће обрисани и подаци о његовој специјализацији.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteClanTima]';
    END

    IF EXISTS (
        SELECT 1 FROM impl.tblLogisticar l
        JOIN deleted d ON l.IdClan = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0012;
        SET @cod = ISNULL(@cod, 50045);
        SET @msg = ISNULL(@msg,
            N'Брисањем ЧЛАНА ТИМА биће обрисани и подаци о његовој специјализацији.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteClanTima]';
    END

    -- Бришемо подтипове па члана
    DELETE FROM impl.tblNaucnik
    WHERE IdClan IN (SELECT IdClan FROM deleted);

    DELETE FROM impl.tblLogisticar
    WHERE IdClan IN (SELECT IdClan FROM deleted);

    DELETE c FROM impl.tblClanTima c
    JOIN deleted d ON c.IdClan = d.IdClan;
END;
GO

-- ===========================================================================
-- 10. impl.trgDeleteLokacija
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteLokacija
ON impl.tblLokacija
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    -- Упозорење ако постоје узорци на локацији
    IF EXISTS (
        SELECT 1 FROM impl.tblUzorak u
        JOIN deleted d ON u.IdLokacija = d.IdLokacija
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0017;
        SET @cod = ISNULL(@cod, 50050);
        SET @msg = ISNULL(@msg,
            N'Приликом брисања ЛОКАЦИЈЕ биће обрисани и сви УЗОРЦИ на тој локацији.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteLokacija]';

    END

    -- Корак 1: Мерења везана за узорке ове локације
    DELETE m
    FROM impl.tblMerenje m
    JOIN impl.tblUzorak u  ON m.IdUzorak   = u.IdUzorak
    JOIN deleted d         ON u.IdLokacija = d.IdLokacija;

    -- Корак 2: Узорци везани за ову локацију
    DELETE u
    FROM impl.tblUzorak u
    JOIN deleted d ON u.IdLokacija = d.IdLokacija;

    -- Корак 3: Бришемо локацију
    DELETE l
    FROM impl.tblLokacija l
    JOIN deleted d ON l.IdLokacija = d.IdLokacija;
END;
GO

-- ===========================================================================
-- 11. impl.trgDeleteNaucnik
--    INSTEAD OF DELETE тригер.
--    Брисањем научника брише се и запис у tblClanTima.
--    Не дозвољава ако члан има ангажовања.
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteNaucnik
ON impl.tblNaucnik
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    IF EXISTS (
        SELECT 1 FROM impl.tblAngazovanje a
        JOIN deleted d ON a.IdClan = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0010;
        SET @cod = ISNULL(@cod, 50043);
        SET @msg = ISNULL(@msg,
            N'Није могуће обрисати ЧЛАНА ТИМА јер постоје његова АНГАЖОВАЊА.');
        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END

    -- Прво бришемо научника
    DELETE n FROM impl.tblNaucnik n
    JOIN deleted d ON n.IdClan = d.IdClan;

    -- Бришемо члана тима само ако нисмо позвани
    -- из trgDeleteClanTima (ниво 1 = директан позив)
    IF TRIGGER_NESTLEVEL() = 1
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0011;
        SET @cod = ISNULL(@cod, 50044);
        SET @msg = ISNULL(@msg,
            N'Брисањем ЧЛАНА ТИМА биће обрисани и подаци о његовој специјализацији.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteNaucnik]';

        DELETE c FROM impl.tblClanTima c
        JOIN deleted d ON c.IdClan = d.IdClan;
    END
END;
GO

-- ===========================================================================
-- 12. impl.trgDeleteLogisticar
--    INSTEAD OF DELETE тригер.
--    Брисањем логистичара брише се и запис у тблЧланТима.
--    Не дозвољава ако члан има ангажовања.
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgDeleteLogisticar
ON impl.tblLogisticar
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msg NVARCHAR(400);
    DECLARE @cod INT;

    IF EXISTS (
        SELECT 1 FROM impl.tblAngazovanje a
        JOIN deleted d ON a.IdClan = d.IdClan
    )
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0010;
        SET @cod = ISNULL(@cod, 50043);
        SET @msg = ISNULL(@msg,
            N'Није могуће обрисати ЧЛАНА ТИМА јер постоје његова АНГАЖОВАЊА.');
        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END

    -- Прво бришемо логистичара
    DELETE l FROM impl.tblLogisticar l
    JOIN deleted d ON l.IdClan = d.IdClan;

    -- Бришемо члана тима само ако нисмо позвани
    -- из trgDeleteClanTima (ниво 1 = директан позив)
    IF TRIGGER_NESTLEVEL() = 1
    BEGIN
        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0012;
        SET @cod = ISNULL(@cod, 50045);
        SET @msg = ISNULL(@msg,
            N'Брисањем ЧЛАНА ТИМА биће обрисани и подаци о његовој специјализацији.');
        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgDeleteLogisticar]';

        DELETE c FROM impl.tblClanTima c
        JOIN deleted d ON c.IdClan = d.IdClan;
    END
END;
GO
-- ===========================================================================
-- 13. impl.trgUpdateDatumProjekta
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgUpdateDatumProjekta
ON impl.tblProjekat
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(DatumOd)
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        -- Провера ангажовања
        IF EXISTS (
            SELECT 1
            FROM impl.tblAngazovanje a
            JOIN inserted i ON a.IdProjekat = i.IdProjekat
            WHERE a.DatumPocetka < i.DatumOd
        )
        BEGIN
            SELECT @cod = SqlThrowCode, @msg = ErrorMessage
            FROM impl.tblErrorCatalog WHERE ErrorCode = 0018;
            SET @cod = ISNULL(@cod, 50060);
            SET @msg = ISNULL(@msg,
                N'Датум почетка пројекта не може бити после датума ангажовања чланова.');
            EXEC impl.uprLogError
                @ErrorNumber   = @cod,
                @ErrorMessage  = @msg,
                @ProcedureName = N'[impl].[trgUpdateDatumProjekta]';
            ROLLBACK TRANSACTION;
            THROW @cod, @msg, 1;
        END

        -- Провера узорака
        IF EXISTS (
            SELECT 1
            FROM impl.tblUzorak u
            JOIN inserted i ON u.IdProjekat = i.IdProjekat
            WHERE CAST(u.VremePrikupljanja AS DATE) < i.DatumOd
        )
        BEGIN
            SELECT @cod = SqlThrowCode, @msg = ErrorMessage
            FROM impl.tblErrorCatalog WHERE ErrorCode = 0019;
            SET @cod = ISNULL(@cod, 50061);
            SET @msg = ISNULL(@msg,
                N'Датум почетка пројекта не може бити после времена прикупљања узорака.');
            EXEC impl.uprLogError
                @ErrorNumber   = @cod,
                @ErrorMessage  = @msg,
                @ProcedureName = N'[impl].[trgUpdateDatumProjekta]';
            ROLLBACK TRANSACTION;
            THROW @cod, @msg, 1;
        END
    END
END;
GO
-- ===========================================================================
-- 14. impl.trgUpdateBudzetProjekta
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgUpdateBudzetProjekta
ON impl.tblProjekat
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(Budzet)
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        -- Провера да ли нови буџет није мањи од
        -- већ остварених трошкова пројекта
        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN deleted d ON i.IdProjekat = d.IdProjekat
            WHERE i.Budzet < ISNULL(d.UkupanTrosak, 0)
        )
        BEGIN
            SELECT @cod = SqlThrowCode, @msg = ErrorMessage
            FROM impl.tblErrorCatalog WHERE ErrorCode = 6002;
            SET @cod = ISNULL(@cod, 56002);
            SET @msg = ISNULL(@msg,
                N'Нови буџет не може бити мањи од већ остварених трошкова пројекта.');
            EXEC impl.uprLogError
                @ErrorNumber   = @cod,
                @ErrorMessage  = @msg,
                @ProcedureName = N'[impl].[trgUpdateBudzetProjekta]';
            ROLLBACK TRANSACTION;
            THROW @cod, @msg, 1;
        END
    END
END;
GO
-- ===========================================================================
-- 15. impl.trgProveriVrstuNaucnik
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgProveriVrstuNaucnik
ON impl.tblNaucnik
AFTER INSERT, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN impl.tblClanTima ct ON i.IdClan = ct.IdClan
        WHERE ct.Vrsta <> N'Научник'
    )
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0020;
        SET @cod = ISNULL(@cod, 50062);
        SET @msg = ISNULL(@msg,
            N'Члан тима није врсте Научник — не може бити унет у табелу НАУЧНИК.');

        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgProveriVrstuNaucnik]';

        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END
END;
GO

-- ===========================================================================
-- 16. impl.trgProveriVrstuLogisticar
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgProveriVrstuLogisticar
ON impl.tblLogisticar
AFTER INSERT, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN impl.tblClanTima ct ON i.IdClan = ct.IdClan
        WHERE ct.Vrsta <> N'Логистичар'
    )
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0021;
        SET @cod = ISNULL(@cod, 50063);
        SET @msg = ISNULL(@msg,
            N'Члан тима није врсте Логистичар — не може бити унет у табелу ЛОГИСТИЧАР.');

        EXEC impl.uprLogError
            @ErrorNumber   = @cod,
            @ErrorMessage  = @msg,
            @ProcedureName = N'[impl].[trgProveriVrstuLogisticar]';

        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END
END;
GO
-- ===========================================================================
-- 17. impl.trgProveriDatumAngazovanja
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgProveriDatumAngazovanja
ON impl.tblAngazovanje
AFTER INSERT, UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(DatumPocetka)
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        -- Провера да ли је датум почетка ангажовања
        -- ранији од датума почетка пројекта
        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN impl.tblProjekat p ON i.IdProjekat = p.IdProjekat
            WHERE i.DatumPocetka < p.DatumOd
        )
        BEGIN
            SELECT @cod = SqlThrowCode, @msg = ErrorMessage
            FROM impl.tblErrorCatalog WHERE ErrorCode = 7005;
            SET @cod = ISNULL(@cod, 57005);
            SET @msg = ISNULL(@msg,
                N'Датум ангажовања не може бити ранији од датума почетка пројекта.');

            EXEC impl.uprLogError
                @ErrorNumber   = @cod,
                @ErrorMessage  = @msg,
                @ProcedureName = N'[impl].[trgProveriDatumAngazovanja]';

            ROLLBACK TRANSACTION;
            THROW @cod, @msg, 1;
        END
    END
END;
GO

-- ===========================================================================
-- 18. impl.trgUpdateUzorak
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgUpdateUzorak
ON impl.tblUzorak
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    DECLARE @idClan     INT;
    DECLARE @idProjekat INT;
    DECLARE @idLokacija INT;
    DECLARE @trenutak   DATETIME2;
    DECLARE @tipUzorka  NVARCHAR(50);

    SELECT
        @idClan     = IdClan,
        @idProjekat = IdProjekat,
        @idLokacija = IdLokacija,
        @trenutak   = VremePrikupljanja,
        @tipUzorka  = TipUzorka
    FROM inserted;

    -- Вредносна ограничења
    EXEC impl.uprValidateUzorakValues
        @tipUzorka  = @tipUzorka,
        @callerName = N'[impl].[trgUpdateUzorak]';

    -- Структурна ограничења
    EXEC impl.uprCheckUzorakConstraints
        @idClan     = @idClan,
        @idProjekat = @idProjekat,
        @idLokacija = @idLokacija,
        @trenutak   = @trenutak,
        @callerName = N'[impl].[trgUpdateUzorak]';
END;
GO
-- ===========================================================================
-- 19. impl.trgZabranaPromeneRB
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgZabranaPromeneRB
ON impl.tblMerenje
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(RB)
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        SELECT @cod = SqlThrowCode, @msg = ErrorMessage
        FROM impl.tblErrorCatalog WHERE ErrorCode = 0022;
        SET @cod = ISNULL(@cod, 50064);
        SET @msg = ISNULL(@msg,
            N'Није дозвољена промена редног броја мерења.');

        ROLLBACK TRANSACTION;
        THROW @cod, @msg, 1;
    END
END;
GO
-- ===========================================================================
-- 20. impl.trgZabaranaMenjanjaDatumaTroska
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgZabaranaMenjanjaDatumaTroska
ON impl.tblTrosak
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(Datum)
    BEGIN
        DECLARE @msg NVARCHAR(400);
        DECLARE @cod INT;

        -- Провера да ли је нови датум трошка
        -- ранији од датума почетка ангажовања
        IF EXISTS (
            SELECT 1
            FROM inserted i
            JOIN impl.tblAngazovanje a
                ON i.IdProjekat = a.IdProjekat
               AND i.IdClan     = a.IdClan
            WHERE i.Datum < a.DatumPocetka
        )
        BEGIN
            SELECT @cod = SqlThrowCode, @msg = ErrorMessage
            FROM impl.tblErrorCatalog WHERE ErrorCode = 8002;
            SET @cod = ISNULL(@cod, 58002);
            SET @msg = ISNULL(@msg,
                N'Трошак не може настати пре почетка ангажовања.');

            EXEC impl.uprLogError
                @ErrorNumber   = @cod,
                @ErrorMessage  = @msg,
                @ProcedureName = N'[impl].[trgZabaranaMenjanjaDatumaTroska]';

            ROLLBACK TRANSACTION;
            THROW @cod, @msg, 1;
        END
    END
END;
GO
-- ===========================================================================
-- 21. impl.trgUpdateVrstaClanTima
-- ===========================================================================
CREATE OR ALTER TRIGGER impl.trgUpdateVrstaClanTima
ON impl.tblClanTima
AFTER UPDATE
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    IF UPDATE(Vrsta)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50065, N'Није дозвољена промена врсте члана тима.', 1;
    END
END;
GO

PRINT N'Тригери у схеми [impl] су успешно креирани.';