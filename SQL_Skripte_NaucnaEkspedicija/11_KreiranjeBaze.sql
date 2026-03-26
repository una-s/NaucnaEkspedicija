/*
**	ПРОЈЕКАТ:	Научна експедиција (NaucnаEkspedicijа)
**	ДАТОТЕКА:	11_KreiranjeBaze.sql
**	ОПИС:		Креирање базе података и основних схема (impl, spec, api_iti, api_mn).
**	ДАТУМ:		14.03.2026.
**	АУТОР:		Уна Станковић
*/

USE master;
GO

-- ===================================================
-- 1. Креирање базе података 
-- ===================================================

-- Ако база већ постоји, обриши је
DROP DATABASE IF EXISTS [NaucnaEkspedicija];
GO

-- Креирање базе са ћириличном колацијом
CREATE DATABASE [NaucnaEkspedicija]
    COLLATE Serbian_Cyrillic_100_CI_AS; -- CI = Case Insensitive (не разликује мала и велика слова)
GO

-- Прелазак у новокреирану базу
USE [NaucnaEkspedicija];
GO

-- ===================================================
-- 2. Креирање слојевите архитектуре (Схема)
-- ===================================================

-- Схема за табеле и тригере
CREATE SCHEMA [impl];
GO

-- Схема за логику и процедуре
CREATE SCHEMA [spec];
GO

-- Схема за Институт за теренска истраживања
CREATE SCHEMA [api_iti];
GO

-- Схема за Министарство науке
CREATE SCHEMA [api_mn];
GO

-- Стандардна dbo схема
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name='dbo')
    EXEC('CREATE SCHEMA dbo;');
GO

PRINT '------------------------------------------------------------------';
PRINT N'  База [NaucnaEkspedicija] и СХЕМЕ су креиране - ' + FORMAT(GETDATE(), '', 'sr-SR');
PRINT '------------------------------------------------------------------';

-- Провера тренутног стања
SELECT 
    name AS [Schema Name], 
    schema_id AS [ID] 
FROM sys.schemas 
WHERE name IN ('impl', 'spec', 'api_iti', 'api_mn');
GO