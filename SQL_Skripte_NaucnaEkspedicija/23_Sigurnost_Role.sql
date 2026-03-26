/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   23_Sigurnost_Role.sql
**  ОПИС:       Креирање апликационих улога и додела дозвола.
**              Спровођење НЗ-9, НЗ-10 и НЗ-11.
**  АУТОР:      Уна Станковић
*/

-- ===========================================================================
-- 0. КРЕИРАЊЕ SQL ЛОГИНА И КОРИСНИКА ЗА C# АПЛИКАЦИЈЕ
-- ===========================================================================
USE [master];
GO

IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'AppITI')
    CREATE LOGIN [AppITI] WITH PASSWORD = 'AppITI_Pass123!';
GO

IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'AppMN')
    CREATE LOGIN [AppMN] WITH PASSWORD = 'AppMN_Pass123!';
GO

-- Усери у master бази — потребни за GRANT на системској процедури
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'AppITI')
    CREATE USER [AppITI] FOR LOGIN [AppITI];
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'AppMN')
    CREATE USER [AppMN] FOR LOGIN [AppMN];
GO

-- GRANT мора бити у master — sp_setapprole је системска процедура
GRANT EXECUTE ON sys.sp_setapprole TO [AppITI];
GRANT EXECUTE ON sys.sp_setapprole TO [AppMN];
GO

-- ===========================================================================
-- Прелазимо у NaucnaEkspedicija за све остало
-- ===========================================================================
USE [NaucnaEkspedicija];
GO

-- Усери у NaucnaEkspedicija — потребни за приступ бази
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'AppITI')
    CREATE USER [AppITI] FOR LOGIN [AppITI];
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'AppMN')
    CREATE USER [AppMN] FOR LOGIN [AppMN];
GO

PRINT N'SQL логини и корисници су успешно креирани.';
GO

-- ===========================================================================
-- 1. Креирање корисничких улога за програмере
-- ===========================================================================
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'DbDeveloper')
    CREATE ROLE [DbDeveloper];
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'DbApiDeveloper')
    CREATE ROLE [DbApiDeveloper];
GO
-- ===========================================================================
-- 1.1. Креирање корисника за програмере
-- ===========================================================================
IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'Una')
    CREATE USER [Una] WITHOUT LOGIN;
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'Milan')
    CREATE USER [Milan] WITHOUT LOGIN;
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'Tamara')
    CREATE USER [Tamara] WITHOUT LOGIN;
GO

-- ===========================================================================
-- 1.2. Додела чланства у улогама
-- ===========================================================================
ALTER ROLE [DbDeveloper]    ADD MEMBER [Una];
ALTER ROLE [DbApiDeveloper] ADD MEMBER [Milan];
ALTER ROLE [DbApiDeveloper] ADD MEMBER [Tamara];
GO

-- ===========================================================================
-- 1.3. Додела дозвола улогама програмера
-- ===========================================================================
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE
    ON SCHEMA::impl TO [DbDeveloper];
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE
    ON SCHEMA::spec TO [DbDeveloper];

GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE
    ON SCHEMA::api_iti TO [DbApiDeveloper];
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE
    ON SCHEMA::api_mn  TO [DbApiDeveloper];
GO

-- ===========================================================================
-- 2. Креирање АПЛИКАЦИОНИХ УЛОГА (За C# апликације)
-- ===========================================================================
IF EXISTS (SELECT * FROM sys.database_principals WHERE name = 'DataProviderITI')
    DROP APPLICATION ROLE [DataProviderITI];
GO
CREATE APPLICATION ROLE [DataProviderITI]
    WITH PASSWORD = 'TerenskaSifra123';
GO

IF EXISTS (SELECT * FROM sys.database_principals WHERE name = 'DataProviderMN')
    DROP APPLICATION ROLE [DataProviderMN];
GO
CREATE APPLICATION ROLE [DataProviderMN]
    WITH PASSWORD = 'BudzetskaSifra456';
GO

-- ===========================================================================
-- 3. ДОДЕЛА ДОЗВОЛА НАД СХЕМАМА
-- ===========================================================================
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::api_iti TO [DataProviderITI];
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::api_mn  TO [DataProviderMN];

DENY SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::impl TO [DataProviderITI];
DENY SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::spec TO [DataProviderITI];
DENY SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::impl TO [DataProviderMN];
DENY SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::spec TO [DataProviderMN];
GO

PRINT N'Безбедносни слој и апликационе улоге су успешно креирани.';
