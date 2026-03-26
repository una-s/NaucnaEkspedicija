/*
**	ПРОЈЕКАТ:	Научнa експедицијa (NaucnaEkspedicija)
**	ДАТОТЕКА:	13_KreiranjeTabela.sql
**	ОПИС:		Комплетно креирање домена, правила и табела.
*/

USE [NaucnaEkspedicija];
GO

-- ===================================================
-- 1. БРИСАЊЕ ПОСТОЈЕЋИХ ТАБЕЛА
-- ===================================================
DROP TABLE IF EXISTS [impl].[tblTrosak];
DROP TABLE IF EXISTS [impl].[tblMerenje];
DROP TABLE IF EXISTS [impl].[tblParametar];
DROP TABLE IF EXISTS [impl].[tblUzorak];
DROP TABLE IF EXISTS [impl].[tblAngazovanje];
DROP TABLE IF EXISTS [impl].[tblLogisticar];
DROP TABLE IF EXISTS [impl].[tblNaucnik];
DROP TABLE IF EXISTS [impl].[tblClanTima];
DROP TABLE IF EXISTS [impl].[tblLokacija];
DROP TABLE IF EXISTS [impl].[tblProjekat];
DROP TABLE IF EXISTS [impl].[tblErrorLog];
GO

-- ===================================================
-- 2. ЧИШЋЕЊЕ ПРАВИЛА И ТИПОВА (Домена)
-- ===================================================

-- Прво одвезујемо правила од типова (иначе SQL не да брисање)
IF EXISTS (SELECT * FROM sys.types WHERE name = 'SIFRA') EXEC sp_unbindrule 'impl.SIFRA';
IF EXISTS (SELECT * FROM sys.types WHERE name = 'NAZIV') EXEC sp_unbindrule 'impl.NAZIV';
IF EXISTS (SELECT * FROM sys.types WHERE name = 'IZNOS') EXEC sp_unbindrule 'impl.IZNOS';

-- Бришемо правила
DROP RULE IF EXISTS [impl].[ruleSifra];
DROP RULE IF EXISTS [impl].[ruleNaziv];
DROP RULE IF EXISTS [impl].[ruleIznos];

-- Бришемо корисничке типове (Домене)
IF EXISTS (SELECT * FROM sys.types WHERE name = 'SIFRA') DROP TYPE [impl].[SIFRA];
IF EXISTS (SELECT * FROM sys.types WHERE name = 'NAZIV') DROP TYPE [impl].[NAZIV];
IF EXISTS (SELECT * FROM sys.types WHERE name = 'IZNOS') DROP TYPE [impl].[IZNOS];
GO

-- ===================================================
-- 3. КРЕИРАЊЕ ДОМЕНА (Типова)
-- ===================================================
CREATE TYPE [impl].[SIFRA] FROM INT;
GO
CREATE TYPE [impl].[NAZIV] FROM NVARCHAR(100);
GO
CREATE TYPE [impl].[IZNOS] FROM DECIMAL(18,2);
GO

-- ===================================================
-- 4. ДЕФИНИСАЊЕ ПРАВИЛА ИНТЕГРИТЕТА ДОМЕНА
-- ===================================================

-- Правило за ШИФРЕ (мора бити > 0)
CREATE RULE [impl].[ruleSifra] AS @val > 0;
GO

-- Правило за НАЗИВЕ (Ћирилица, велики почетак, мин 2 знака, без бројева)
CREATE RULE [impl].[ruleNaziv] AS 
    @val LIKE '[А-Ш]%' 
    AND LEN(@val) >= 2 
    AND @val NOT LIKE '%[0-9]%';
GO

-- Правило за ИЗНОСЕ (позитивна вредност)
CREATE RULE [impl].[ruleIznos] AS @val > 0;
GO

-- ===================================================
-- 5. ВЕЗИВАЊЕ ПРАВИЛА ЗА ДОМЕНЕ
-- ===================================================
EXEC sp_bindrule '[impl].[ruleSifra]', '[impl].[SIFRA]';
GO
EXEC sp_bindrule '[impl].[ruleNaziv]', '[impl].[NAZIV]';
GO
EXEC sp_bindrule '[impl].[ruleIznos]', '[impl].[IZNOS]';
GO

-- ===================================================
-- 6. КРЕИРАЊЕ ТАБЕЛА 
-- ===================================================

CREATE TABLE [impl].[tblProjekat] (
    IdProjekat    [impl].[SIFRA] IDENTITY PRIMARY KEY,
    Naziv         [impl].[NAZIV] NOT NULL UNIQUE,
    DatumOd       DATE NOT NULL,
    Budzet        [impl].[IZNOS] NOT NULL,
    UkupanTrosak  [impl].[IZNOS] NULL
);

CREATE TABLE [impl].[tblLokacija] (
    IdLokacija    [impl].[SIFRA] IDENTITY PRIMARY KEY,
    Naziv         [impl].[NAZIV] NOT NULL,
    GeografskaSirina DECIMAL(9,6) NOT NULL CHECK (GeografskaSirina BETWEEN -90 AND 90),
    GeografskaDuzina DECIMAL(9,6) NOT NULL CHECK (GeografskaDuzina BETWEEN -180 AND 180),
    TipLokacije   NVARCHAR(50) NOT NULL CHECK (TipLokacije IN (N'Извориште', N'Речни ток', N'Шумски предео', N'Пећина', N'Планински врх', N'Археолошки локалитет', N'Бушотина')),
    UkupanBrojUzoraka INT NULL
);

CREATE TABLE [impl].[tblClanTima] (
    IdClan        [impl].[SIFRA] IDENTITY PRIMARY KEY,
    Ime           [impl].[NAZIV] NOT NULL,
    Prezime       [impl].[NAZIV] NOT NULL,
    BrojPasosa    CHAR(9) NOT NULL UNIQUE CHECK (BrojPasosa LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    Vrsta         NVARCHAR(50) NOT NULL CHECK (Vrsta IN (N'Научник', N'Логистичар'))
);

CREATE TABLE [impl].[tblNaucnik] (
    IdClan        [impl].[SIFRA] PRIMARY KEY,
    Titula        NVARCHAR(50) NOT NULL CHECK (Titula IN (N'Доктор', N'Мастер', N'Специјалиста')),
    UzaNaucnaOblast [impl].[NAZIV] NOT NULL,

    CONSTRAINT FK_Naucnik_ClanTima FOREIGN KEY (IdClan)
        REFERENCES [impl].[tblClanTima](IdClan)
 
);

CREATE TABLE [impl].[tblLogisticar] (
    IdClan        [impl].[SIFRA] PRIMARY KEY ,
    KategorijaDozvole CHAR(2) NOT NULL CHECK (KategorijaDozvole IN (N'Б', N'Ц1', N'Ц', N'Д1', N'Д', N'БЕ', N'ЦЕ')),
    ZaduzenaOprema NVARCHAR(200) NULL,

    CONSTRAINT FK_Logisticar_ClanTima FOREIGN KEY (IdClan)
        REFERENCES [impl].[tblClanTima](IdClan)

);

CREATE TABLE [impl].[tblAngazovanje] (
    
    IdProjekat    [impl].[SIFRA] NOT NULL,
    IdClan        [impl].[SIFRA] NOT NULL,
    DatumPocetka  DATE NOT NULL,
    Uloga         [impl].[NAZIV] NOT NULL,

    CONSTRAINT PK_Angazovanje PRIMARY KEY (IdProjekat, IdClan),
    

   CONSTRAINT FK_Angazovanje_Projekat FOREIGN KEY (IdProjekat)
        REFERENCES [impl].[tblProjekat](IdProjekat),


    CONSTRAINT FK_Angazovanje_Clan FOREIGN KEY (IdClan)
        REFERENCES [impl].[tblClanTima](IdClan)
        
);

CREATE TABLE [impl].[tblUzorak] (
    IdUzorak          [impl].[SIFRA] IDENTITY PRIMARY KEY,
    TipUzorka         NVARCHAR(50) NOT NULL CHECK (TipUzorka IN (N'Вода', N'Земљиште', N'Ваздух', N'Биљни материјал', N'Минерал')),
    VremePrikupljanja DATETIME2 NOT NULL,
    IdLokacija        [impl].[SIFRA] NOT NULL,
    
    --спољни кључеви ка агрегацији морају бити оба
    IdProjekat        [impl].[SIFRA] NOT NULL,
    IdClan            [impl].[SIFRA] NOT NULL,

   CONSTRAINT FK_Uzorak_Lokacija FOREIGN KEY (IdLokacija)
        REFERENCES [impl].[tblLokacija](IdLokacija),
        

    CONSTRAINT FK_Uzorak_Angazovanje FOREIGN KEY (IdProjekat, IdClan)
        REFERENCES [impl].[tblAngazovanje](IdProjekat, IdClan)
      
);

-- додајемо unique constraint на научника и време прикупљања - огр 16.
ALTER TABLE impl.tblUzorak
ADD CONSTRAINT uq_NaucnikVreme 
    UNIQUE (IdClan, VremePrikupljanja);

CREATE TABLE [impl].[tblParametar] (
    IdParametar   [impl].[SIFRA] IDENTITY PRIMARY KEY,
    Naziv         [impl].[NAZIV] NOT NULL UNIQUE,
    JedinicaMere  NVARCHAR(20) NOT NULL
);

CREATE TABLE [impl].[tblMerenje] (
    IdUzorak    [impl].[SIFRA] NOT NULL,
    RB          [impl].[SIFRA] NOT NULL,
    Vrednost    DECIMAL(12,4)  NOT NULL,
    IdParametar [impl].[SIFRA] NOT NULL,

    PRIMARY KEY (IdUzorak, RB),

    CONSTRAINT FK_Merenje_Uzorak FOREIGN KEY (IdUzorak)
        REFERENCES [impl].[tblUzorak](IdUzorak),


    CONSTRAINT FK_Merenje_Parametar FOREIGN KEY (IdParametar)
        REFERENCES [impl].[tblParametar](IdParametar)
);

CREATE TABLE [impl].[tblTrosak] (
    IdTrosak      [impl].[SIFRA] IDENTITY PRIMARY KEY,
    Datum         DATE NOT NULL,
    Opis          [impl].[NAZIV] NOT NULL,
    Iznos         [impl].[IZNOS] NOT NULL,
    
    
    IdProjekat    [impl].[SIFRA] NOT NULL,
    IdClan        [impl].[SIFRA] NOT NULL,

    
    CONSTRAINT FK_Trosak_Angazovanje FOREIGN KEY (IdProjekat, IdClan)
        REFERENCES [impl].[tblAngazovanje](IdProjekat, IdClan)
       
);

-- =====================================================
-- Централизовани каталог грешака (impl.tblErrorCatalog)
-- Све поруке из ВПИ и СПИ табела документа налазе
-- се овде — нема хардкодованих порука у процедурама.
-- Шема кодова:
--   10xx → вредносна огр. УЗОРКА
--   20xx → структурна огр. УЗОРКА
--   30xx → вредносна огр. МЕРЕЊА
--   40xx → структурна огр. МЕРЕЊА
--   50xx → вредносна огр. БУЏЕТА
--   60xx → структурна огр. БУЏЕТА
--   70xx → огр. АНГАЖОВАЊА
--   80xx → огр. ТРОШКА
--   90xx → системске грешке
-- =====================================================
DROP TABLE IF EXISTS impl.tblErrorCatalog;
CREATE TABLE impl.tblErrorCatalog (
     ErrorCode    INT           NOT NULL
                  CONSTRAINT PK_tblErrorCatalog PRIMARY KEY
    ,SqlThrowCode INT           NOT NULL --број који се прослеђује у THROW наредби
                  CONSTRAINT CHK_ErrorCatalog_SqlThrowCode
                  CHECK (SqlThrowCode >= 50000)
    ,Severity     CHAR(5)       NOT NULL --озбиљност грешке
                  CONSTRAINT CHK_ErrorCatalog_Severity
                  CHECK (Severity IN ('Warn', 'Info', 'Error'))
    ,ErrorMessage NVARCHAR(400) NOT NULL
);
GO

USE [NaucnaEkspedicija];
GO

CREATE TABLE [impl].[tblErrorLog](
    LogId         INT IDENTITY PRIMARY KEY,
    ErrorNumber   INT,
    ErrorMessage  NVARCHAR(400),
    ProcedureName NVARCHAR(128),
    LogDate       DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO

PRINT N'Успешно извршено: Домени, Правила и Табеле су спремни!';