/*
**  ПРОЈЕКАТ:   Научна експедиција (NaucnaEkspedicija)
**  ДАТОТЕКА:   31_testovi_fz.sql
**  ОПИС:       Тестови функционалних и нефункционалних захтева.
**  АУТОР:      Уна Станковић
*/

USE [NaucnaEkspedicija];
GO

-- =====================================================
-- TEST FZ-1: Евиденција свих ентитета система
-- Очекивано: Све табеле садрже податке
-- =====================================================
SELECT 'Пројекти'    AS Entitet, COUNT(*) AS BrojRedova FROM impl.tblProjekat
UNION ALL
SELECT 'Локације',                COUNT(*)              FROM impl.tblLokacija
UNION ALL
SELECT 'Чланови тима',            COUNT(*)              FROM impl.tblClanTima
UNION ALL
SELECT 'Научници',                COUNT(*)              FROM impl.tblNaucnik
UNION ALL
SELECT 'Логистичари',             COUNT(*)              FROM impl.tblLogisticar
UNION ALL
SELECT 'Ангажовања',              COUNT(*)              FROM impl.tblAngazovanje
UNION ALL
SELECT 'Узорци',                  COUNT(*)              FROM impl.tblUzorak
UNION ALL
SELECT 'Мерења',                  COUNT(*)              FROM impl.tblMerenje
UNION ALL
SELECT 'Трошкови',                COUNT(*)              FROM impl.tblTrosak;
GO
GO

-- =====================================================
-- TEST FZ-2: Атрибути пројекта
-- Очекивано: Сви пројекти имају ИдПројекат, Назив,
-- ДатумОд, Буџет и УкупанТрошак (израчунат аутоматски)
-- =====================================================
SELECT
    IdProjekat,
    Naziv,
    DatumOd,
    Budzet,
    UkupanTrosak
FROM impl.tblProjekat
ORDER BY IdProjekat;
GO

-- =====================================================
-- TEST FZ-3: Атрибути локације и УкупанБројУзорака
-- Очекивано: Све локације имају попуњене атрибуте,
-- УкупанБројУзорака је аутоматски израчунат тригером
-- trg_AzurirajBrojUzoraka при уносу узорака
-- =====================================================
SELECT
    IdLokacija,
    Naziv,
    TipLokacije,
    GeografskaSirina,
    GeografskaDuzina,
    UkupanBrojUzoraka
FROM impl.tblLokacija
ORDER BY IdLokacija;
GO

-- =====================================================
-- TEST FZ-3 (негативни тест): Директна измена
-- UkupanBrojUzoraka мора бити одбијена тригером
-- trgZabranaMenjanjaBrojUzoraka
-- Очекивано: Грешка — није дозвољено директно мењање
-- овај захтев се може тестирати и кроз МН апликацију, приказивањем
-- броја узорака за локације
-- =====================================================
BEGIN TRY
    UPDATE impl.tblLokacija
    SET UkupanBrojUzoraka = 999
    WHERE IdLokacija = 1;
    PRINT 'ГРЕШКА — UPDATE је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Директна измена је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-4: Атрибути узорка
-- Очекивано: Сви узорци имају ИдУзорак, ТипУзорка
-- и прецизно ВремеПрикупљања
-- проверу овог захтева имамо и у ИТИ апликацији, где корисник кроз прву опцију из менија
-- (Унос узорка) бира тип узорка
-- =====================================================
SELECT
    IdUzorak,
    TipUzorka,
    VremePrikupljanja,
    IdLokacija,
    IdProjekat,
    IdClan
FROM impl.tblUzorak
ORDER BY IdUzorak;
GO

-- =====================================================
-- TEST FZ-4 (негативни тест): ТипУзорка мора бити
-- из дозвољеног скупа вредности
-- Очекивано: Грешка — тип 'Камен' није дозвољен
-- =====================================================
BEGIN TRY
    EXEC spec.upr_UbaciUzorak
        @tipUzorka  = N'Камен',
        @idLokacija = 1,
        @idProjekat = 1,
        @idClan     = 1;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећи тип узорка је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-5: Узорак везан за Локацију и Ангажовање
-- Очекивано: Сваки узорак има IdLokacija и пар
-- (IdProjekat, IdClan) који постоји у tblAngazovanje
-- тест овог захтева имамо и у ИТИ апликацији (1. опција менија), 
-- где ако унесемо непостојећи идЛокација или идАнгажовање добићемо одговарајућу грешку
-- =====================================================
SELECT
    u.IdUzorak,
    u.TipUzorka,
    u.IdLokacija,
    l.Naziv        AS Lokacija,
    u.IdProjekat,
    u.IdClan,
    a.Uloga        AS Angazovanje,
    a.DatumPocetka
FROM impl.tblUzorak u
JOIN impl.tblLokacija    l ON u.IdLokacija  = l.IdLokacija
JOIN impl.tblAngazovanje a ON u.IdProjekat  = a.IdProjekat
                          AND u.IdClan      = a.IdClan
ORDER BY u.IdUzorak;
GO

-- =====================================================
-- TEST FZ-5 (негативни тест 1): Унос узорка са
-- непостојећом локацијом мора бити одбијен
-- Очекивано: Грешка — Не постоји наведена ЛОКАЦИЈА. Није могуће унети нови УЗОРАК.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_UbaciUzorak
        @tipUzorka  = N'Вода',
        @idLokacija = 999,
        @idProjekat = 1,
        @idClan     = 1;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећа локација је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-5 (негативни тест 2): Унос узорка без
-- постојећег ангажовања мора бити одбијен
-- Очекивано: Грешка — Не постоји наведено АНГАЖОВАЊЕ. Није могуће унети нови УЗОРАК.
-- на пројекту 1
-- =====================================================
BEGIN TRY
    EXEC spec.upr_UbaciUzorak
        @tipUzorka  = N'Вода',
        @idLokacija = 1,
        @idProjekat = 1,
        @idClan     = 2;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојеће ангажовање је исправно одбијено: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-6: Атрибути мерења — слаби ентитет
-- Очекивано: Свако мерење има РБ и Вредност,
-- РБ је јединствен у оквиру узорка (не глобално)
-- =====================================================
SELECT
    m.IdUzorak,
    m.RB,
    m.Vrednost,
    m.IdParametar,
    p.Naziv       AS Parametar,
    p.JedinicaMere
FROM impl.tblMerenje   m
JOIN impl.tblParametar p ON m.IdParametar = p.IdParametar
ORDER BY m.IdUzorak, m.RB;
GO

-- =====================================================
-- TEST FZ-6: РБ се аутоматски генерише као MAX(RB)+1
-- Очекивано: Ново мерење за узорак 1 добија РБ = 3
-- јер већ постоје РБ 1 и РБ 2
-- провера кроз 2. опцију менија ИТИ апликације, не дозвољава се унос РБ-а
-- приликом евидентирања мерења, јер се исти уноси аутоматски
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertMerenje
        @idUzorak    = 1,
        @vrednost    = 5.5,
        @idParametar = 3;

    SELECT m.IdUzorak, m.RB, m.Vrednost, m.IdParametar
    FROM impl.tblMerenje m
    WHERE m.IdUzorak = 1
    ORDER BY m.RB;

    PRINT 'OK — Мерење је успешно унето са аутоматским РБ.';
END TRY
BEGIN CATCH
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Вратимо стање — бришемо тест мерење
DELETE FROM impl.tblMerenje
WHERE IdUzorak = 1 AND RB = 3;
GO

-- =====================================================
-- TEST FZ-7: Атрибути параметра и веза са мерењем
-- Очекивано: Сви параметри имају Назив и ЈединицаМере,
-- свако мерење је везано за валидан параметар
-- =====================================================
SELECT
    p.IdParametar,
    p.Naziv,
    p.JedinicaMere,
    COUNT(m.IdUzorak) AS BrojMerenja
FROM impl.tblParametar p
LEFT JOIN impl.tblMerenje m ON p.IdParametar = m.IdParametar
GROUP BY p.IdParametar, p.Naziv, p.JedinicaMere
ORDER BY p.IdParametar;
GO

-- =====================================================
-- TEST FZ-7 (негативни тест 1): Унос мерења са
-- непостојећим параметром мора бити одбијен
-- Очекивано: Грешка — Не постоји наведени ПАРАМЕТАР. Није могуће унети МЕРЕЊЕ.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertMerenje
        @idUzorak    = 1,
        @vrednost    = 5.5,
        @idParametar = 999;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећи параметар је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-7 (негативни тест 2): Измена или брисање
-- параметра мора бити одбијено тригером
-- trgZabranaMenjanjaParametra
-- Очекивано: Грешка — Није дозвољена измена или брисање дефинисаних научних параметара
-- или Није могуће обрисати ПАРАМЕТАР јер постоје МЕРЕЊА која су за њега везана.
-- =====================================================
BEGIN TRY
    UPDATE impl.tblParametar
    SET Naziv = N'Тест'
    WHERE IdParametar = 1;
    PRINT 'ГРЕШКА — UPDATE је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Измена параметра је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

BEGIN TRY
    DELETE FROM impl.tblParametar
    WHERE IdParametar = 1;
    PRINT 'ГРЕШКА — DELETE је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Брисање параметра је исправно одбијено: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-8: Веза мерење → узорак (1 према N)
-- Очекивано: Свако мерење је везано за постојећи
-- узорак, један узорак може имати више мерења
-- тест кроз ИТИ апликацију (индиректно, 2. опција менија), ако успешно унесемо 
-- мерење за дати узорак, то потврђује постојање везе између њих
-- =====================================================
SELECT
    u.IdUzorak,
    u.TipUzorka,
    COUNT(m.RB) AS BrojMerenja
FROM impl.tblUzorak u
LEFT JOIN impl.tblMerenje m ON u.IdUzorak = m.IdUzorak
GROUP BY u.IdUzorak, u.TipUzorka
ORDER BY u.IdUzorak;
GO

-- =====================================================
-- TEST FZ-8 (негативни тест): Унос мерења за
-- непостојећи узорак мора бити одбијен
-- Очекивано: Грешка — Не постоји наведени УЗОРАК. Није могуће унети МЕРЕЊЕ.
-- тестирање овог захтева је могуће и кроз ИТИ апликацију (2. Евидентирање мерења)
-- ако се унесе погрешан ид узорка, добиће се иста грешка
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertMerenje
        @idUzorak    = 999,
        @vrednost    = 5.5,
        @idParametar = 1;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећи узорак је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-8 (негативни тест 2): Брисање узорка
-- треба да каскадно обрише и сва мерења
-- Очекивано: Узорак и сва његова мерења су обрисани.,
-- узорак 3 има само 1 мерење
-- =====================================================
BEGIN TRY
    BEGIN TRANSACTION;

        SELECT m.IdUzorak, m.RB, m.Vrednost
        FROM impl.tblMerenje m
        WHERE m.IdUzorak = 3;

        DELETE FROM impl.tblUzorak WHERE IdUzorak = 3;

        SELECT COUNT(*) AS PreostaloMerenja
        FROM impl.tblMerenje
        WHERE IdUzorak = 3;

        PRINT 'OK — Узорак и сва његова мерења су обрисани.';

    ROLLBACK TRANSACTION;
    PRINT 'Трансакција поништена — подаци враћени.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-9: Атрибути члана тима
-- Очекивано: Сви чланови имају ИдЧлан, Име, Презиме,
-- БројПасоша и Врсту члана
-- =====================================================
SELECT
    IdClan,
    Ime,
    Prezime,
    BrojPasosa,
    Vrsta
FROM impl.tblClanTima
ORDER BY IdClan;
GO

-- =====================================================
-- TEST FZ-9 (негативни тест): БројПасоша мора бити
-- јединствен низ од тачно 9 цифара
-- Очекивано: Грешка — генеричка порука sql servera о нарушеном CHECK constraint
-- =====================================================
BEGIN TRY
    INSERT INTO impl.tblClanTima
        (Ime, Prezime, BrojPasosa, Vrsta)
    VALUES
        (N'Тест', N'Тестић', '123', N'Научник');
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећи број пасоша је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-10: Класификација чланова тима
-- Очекивано: Сваки члан је или Научник или Логистичар,
-- не може бити ни једно ни друго
-- =====================================================
SELECT
    ct.IdClan,
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    ct.Vrsta,
    n.Titula                   AS NaucnikTitula,
    n.UzaNaucnaOblast          AS NaucnikOblast,
    l.KategorijaDozvole        AS LogisticarDozvola,
    l.ZaduzenaOprema           AS LogisticarOprema
FROM impl.tblClanTima ct
LEFT JOIN impl.tblNaucnik   n ON ct.IdClan = n.IdClan
LEFT JOIN impl.tblLogisticar l ON ct.IdClan = l.IdClan
ORDER BY ct.Vrsta, ct.IdClan;
GO

-- =====================================================
-- TEST FZ-10 (негативни тест): Врста члана мора бити
-- из скупа {Научник, Логистичар}
-- Очекивано: Грешка — The INSERT statement conflicted with the CHECK constraint "CK__tblClanTi__Vrsta__0169315C".
-- =====================================================
BEGIN TRY
    INSERT INTO impl.tblClanTima
        (Ime, Prezime, BrojPasosa, Vrsta)
    VALUES
        (N'Тест', N'Тестић', '123456789', N'Техничар');
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећа врста члана је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-11: Подаци о научницима и логистичарима
-- Очекивано: Научници имају Титулу и УжуНаучнуОбласт,
-- логистичари имају КатегоријуДозволе и ЗадужenuОпрему
-- =====================================================
SELECT
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    n.Titula,
    n.UzaNaucnaOblast
FROM impl.tblNaucnik n
JOIN impl.tblClanTima ct ON n.IdClan = ct.IdClan
ORDER BY ct.IdClan;
GO

SELECT
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    l.KategorijaDozvole,
    l.ZaduzenaOprema
FROM impl.tblLogisticar l
JOIN impl.tblClanTima ct ON l.IdClan = ct.IdClan
ORDER BY ct.IdClan;
GO

-- =====================================================
-- TEST FZ-11 (негативни тест 1): Титула мора бити
-- из скупа {Доктор, Мастер, Специјалиста}
-- Очекивано: Грешка — The INSERT statement conflicted with the CHECK constraint "CK__tblNaucni__Titul__04459E07".
-- =====================================================
BEGIN TRY
    INSERT INTO impl.tblNaucnik
        (IdClan, Titula, UzaNaucnaOblast)
    VALUES
        (3, N'Професор', N'Биологија');
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећа титула је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-11 (негативни тест 2): КатегоријаДозволе
-- мора бити из скупа {Б, Ц1, Ц, Д1, Д, БЕ, ЦЕ}
-- Очекивано: Грешка — The INSERT statement conflicted with the CHECK constraint "CK__tblLogist__Kateg__08162EEB".
-- =====================================================
BEGIN TRY
    INSERT INTO impl.tblLogisticar
        (IdClan, KategorijaDozvole, ZaduzenaOprema)
    VALUES
        (1, N'А', N'Тест опрема');
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећа категорија дозволе је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-11 (негативни тест 3): Научник мора имати
-- постојећи ИдЧлан у тблЧланТима
-- Очекивано: Грешка — The INSERT statement conflicted with the FOREIGN KEY constraint "FK_Naucnik_ClanTima".
-- =====================================================
BEGIN TRY
    INSERT INTO impl.tblNaucnik
        (IdClan, Titula, UzaNaucnaOblast)
    VALUES
        (999, N'Доктор', N'Биологија');
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећи члан је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-12: Веза пројекат ↔ члан тима кроз ангажовање
-- Очекивано: Сваки пројекат има своје чланове,
-- сваки члан може бити на више пројеката

--FZ-12 има тест кроз апликацију — опција 6. Унос ангажовања у ИТИ апликацији.
-- =====================================================
SELECT
    p.Naziv        AS Projekat,
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    ct.Vrsta,
    a.DatumPocetka,
    a.Uloga
FROM impl.tblAngazovanje a
JOIN impl.tblProjekat  p  ON a.IdProjekat = p.IdProjekat
JOIN impl.tblClanTima  ct ON a.IdClan     = ct.IdClan
ORDER BY p.IdProjekat, ct.IdClan;
GO

-- =====================================================
-- TEST FZ-12 (негативни тест 1): Унос ангажовања
-- за непостојећи пројекат мора бити одбијен
-- Очекивано: Грешка — Не постоји наведени ПРОЈЕКАТ. Није могуће унети АНГАЖОВАЊЕ.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = 999,
        @idClan       = 1,
        @datumPocetka = '2024-01-01',
        @uloga        = N'Тест улога';
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећи пројекат је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-12 (негативни тест 2): Унос ангажовања
-- за непостојећег члана мора бити одбијен
-- Очекивано: Грешка — Не постоји наведени ЧЛАН ТИМА. Није могуће унети АНГАЖОВАЊЕ.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = 1,
        @idClan       = 999,
        @datumPocetka = '2023-05-05',
        @uloga        = N'Тест улога';
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојећи члан је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-12 (негативни тест 3): Исти члан не може
-- бити два пута ангажован на истом пројекту
-- Очекивано: Грешка — Овај члан тима је већ ангажован на наведеном пројекту.
-- на пројекту 1
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = 1,
        @idClan       = 1,
        @datumPocetka = '2023-05-05',
        @uloga        = N'Тест улога';
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Дупло ангажовање је исправно одбијено: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-13: Атрибути ангажовања
-- Очекивано: Свако ангажовање има ДатумПочетка
-- и Улогу
--FZ-13 има тест кроз апликацију — опција 6. Унос ангажовања u ИТИ апликацији.
-- =====================================================
SELECT
    a.IdProjekat,
    p.Naziv        AS Projekat,
    a.IdClan,
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    a.DatumPocetka,
    a.Uloga
FROM impl.tblAngazovanje a
JOIN impl.tblProjekat  p  ON a.IdProjekat = p.IdProjekat
JOIN impl.tblClanTima  ct ON a.IdClan     = ct.IdClan
ORDER BY a.IdProjekat, a.IdClan;
GO

-- =====================================================
-- TEST FZ-13 (негативни тест 1): ДатумПочетка
-- не сме бити NULL
-- Очекивано: Грешка — Датум почетка ангажовања је обавезан.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = 1,
        @idClan       = 2,
        @datumPocetka = NULL,
        @uloga        = N'Тест улога';
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — NULL датум је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-13 (негативни тест 2): Улога мора почети
-- великим ћириличним словом, имати мин. 2 слова
-- и бити без цифара
-- Очекивано: Грешка — Улога мора почети великим словом ћирилице, имати мин. 2 слова и бити без цифара.
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertAngazovanje
        @idProjekat   = 1,
        @idClan       = 2,
        @datumPocetka = '2023-05-05',
        @uloga        = N'istrazivac1';
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећа улога је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-14: Атрибути трошка
-- Очекивано: Сви трошкови имају ИдТрошак, Датум,
-- Опис и Износ
-- FZ-14 има тетс кроз апликацију — опција 3. Унос трошка u ИТИ апликацији.
-- =====================================================
SELECT
    t.IdTrosak,
    t.Datum,
    t.Opis,
    t.Iznos,
    t.IdProjekat,
    t.IdClan,
    ct.Ime + N' ' + ct.Prezime AS ClanTima
FROM impl.tblTrosak    t
JOIN impl.tblClanTima  ct ON t.IdClan = ct.IdClan
ORDER BY t.IdTrosak;
GO

-- =====================================================
-- TEST FZ-14 (негативни тест 1): Унос трошка за
-- непостојеће ангажовање мора бити одбијен
-- Очекивано: Грешка — Не постоји наведено АНГАЖОВАЊЕ. Није могуће унети ТРОШАК
-- помоћна процедура
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertTrosak
        @idProjekat = 1,
        @idClan     = 2,
        @datum      = '2023-06-15',
        @opis       = N'Тест трошак',
        @iznos      = 1000.00;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Непостојеће ангажовање је исправно одбијено: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-14 (негативни тест 2): Износ трошка
-- мора бити децималан број већи од нуле
-- Очекивано: Грешка — A column insert or update conflicts with a rule imposed by a previous CREATE RULE statement
-- нарушено ограничење домена
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertTrosak
        @idProjekat = 1,
        @idClan     = 1,
        @datum      = '2023-06-15',
        @opis       = N'Тест трошак',
        @iznos      = -500.00;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Негативан износ је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-14 (негативни тест 3): Опис трошка мора
-- почети великим ћириличним словом
-- Очекивано: Грешка — 'test opis' није валидан опис
-- исто за домен нарушено ограничење
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertTrosak
        @idProjekat = 1,
        @idClan     = 1,
        @datum      = '2023-06-15',
        @opis       = N'test opis',
        @iznos      = 1000.00;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Неважећи опис је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-15: Трошак везан за ангажовање
-- Очекивано: Сваки трошак је везан за постојеће
-- ангажовање (IdProjekat, IdClan)
-- FZ-15 има тест кроз апликацију — опција 3. Унос трошка i 4. Брисање трошка у ИТИ апликацији.
-- =====================================================
SELECT
    t.IdTrosak,
    t.Opis,
    t.Iznos,
    t.Datum,
    p.Naziv        AS Projekat,
    ct.Ime + N' ' + ct.Prezime AS ClanTima,
    a.Uloga        AS Angazovanje
FROM impl.tblTrosak    t
JOIN impl.tblAngazovanje a  ON t.IdProjekat = a.IdProjekat
                           AND t.IdClan     = a.IdClan
JOIN impl.tblProjekat  p   ON t.IdProjekat  = p.IdProjekat
JOIN impl.tblClanTima  ct  ON t.IdClan      = ct.IdClan
ORDER BY t.IdTrosak;
GO

-- =====================================================
-- TEST FZ-15 (негативни тест): Брисањем ангажовања
-- бришу се и сви повезани трошкови каскадно
-- Очекивано: Ангажовање (1,1) има трошкове,
-- брисањем ангажовања бришу се и трошкови
-- =====================================================
BEGIN TRY
    BEGIN TRANSACTION;

        -- Пре брисања — трошкови ангажовања (1,1)
        SELECT t.IdTrosak, t.Opis, t.Iznos
        FROM impl.tblTrosak t
        WHERE t.IdProjekat = 1 AND t.IdClan = 1;

        -- Бришемо ангажовање
        DELETE FROM impl.tblAngazovanje
        WHERE IdProjekat = 1 AND IdClan = 1;

        -- После брисања — треба да буде 0 трошкова
        SELECT COUNT(*) AS PreostaloTroskova
        FROM impl.tblTrosak
        WHERE IdProjekat = 1 AND IdClan = 1;

        PRINT 'OK — Ангажовање и сви повезани трошкови су обрисани.';

    ROLLBACK TRANSACTION;
    PRINT 'Трансакција поништена — подаци враћени.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-16: Израчунавање укупног трошка пројекта
-- Очекивано: Функција враћа суму свих трошкова,
-- тригер аутоматски ажурира UkupanTrosak
-- FZ-16 има тест кроз апликацију — опција 
-- 1.Статистика пројеката у MN апликацији приказује UkupanTrosak за сваки пројекат.
-- =====================================================
SELECT
    p.Naziv                                          AS Projekat,
    p.UkupanTrosak                                   AS UkupanTrosakKolona,
    spec.fns_UkupanTrosakProjekta(p.IdProjekat)      AS FunkcijaVraca
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-16: Провера да функција и колона дају
-- исти резултат
-- Очекивано: Разлика мора бити 0 за све пројекте
-- =====================================================
SELECT
    p.Naziv AS Projekat,
    CASE
        WHEN p.UkupanTrosak = spec.fns_UkupanTrosakProjekta(p.IdProjekat)
            THEN 'OK — Вредности се поклапају'
        WHEN p.UkupanTrosak IS NULL
         AND spec.fns_UkupanTrosakProjekta(p.IdProjekat) IS NULL
            THEN 'OK — Обе вредности су NULL'
        ELSE 'ГРЕШКА — Вредности се не поклапају!'
    END AS Status
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-16: UkupanTrosak се аутоматски ажурира
-- при уносу новог трошка
-- Очекивано: После уноса трошка UkupanTrosak расте
-- =====================================================
BEGIN TRY
    BEGIN TRANSACTION;

        -- Пре уноса
        SELECT p.Naziv, p.UkupanTrosak AS Pre
        FROM impl.tblProjekat p
        WHERE p.IdProjekat = 1;

        -- Уносимо тест трошак
        EXEC spec.upr_InsertTrosak
            @idProjekat = 1,
            @idClan     = 1,
            @datum      = '2023-07-01',
            @opis       = N'Тест трошак',
            @iznos      = 10000.00;

        -- После уноса
        SELECT p.Naziv, p.UkupanTrosak AS Posle
        FROM impl.tblProjekat p
        WHERE p.IdProjekat = 1;

        PRINT 'OK — УкупанТрошак је аутоматски ажуриран.';

    ROLLBACK TRANSACTION;
    PRINT 'Трансакција поништена — подаци враћени.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-16 (негативни тест): Директна измена
-- UkupanTrosak мора бити одбијена
-- Очекивано: Није дозвољено непосредно мењање укупног трошка пројекта
-- Грешка из каталога ErrorCode 0002
-- =====================================================
BEGIN TRY
    UPDATE impl.tblProjekat
    SET UkupanTrosak = 999999.00
    WHERE IdProjekat = 1;
    PRINT 'ГРЕШКА — UPDATE је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Директна измена је исправно одбијена: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-17: Буџет мора бити >= укупним трошковима
-- Очекивано: Ниједан пројекат не сме имати
-- UkupanTrosak > Budzet
-- FZ-17 има тест кроз апликацију — опција 10. Промена буџета 
-- у MN апликацији, и опција 3. Унос трошка у ITI апликацији.
-- =====================================================
SELECT
    p.Naziv                                              AS Projekat,
    p.Budzet,
    p.UkupanTrosak,
    p.Budzet - ISNULL(p.UkupanTrosak, 0)                AS Preostalo,
    CAST(ISNULL(p.UkupanTrosak, 0) / p.Budzet * 100
        AS DECIMAL(5,1))                                 AS ProcenatPotrosnje,
    CASE
        WHEN ISNULL(p.UkupanTrosak, 0) <= p.Budzet
            THEN 'OK — Буџет није прекорачен'
        ELSE 'ГРЕШКА — Буџет је прекорачен!'
    END                                                  AS Status
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-17 (негативни тест): Унос трошка који
-- би прекорачио буџет мора бити одбијен
-- Очекивано: Грешка — Укупни трошкови не смеју премашити буџет пројекта.
-- пројекат 2 има буџет 850000
-- а већ је потрошено 785000, покушавамо да додамо
-- 100000 што би прешло буџет
-- =====================================================
BEGIN TRY
    EXEC spec.upr_InsertTrosak
        @idProjekat = 2,
        @idClan     = 2,
        @datum      = '2024-06-01',
        @opis       = N'Трошак преко буџета',
        @iznos      = 100000.00;
    PRINT 'ГРЕШКА — Унос је прошао, а требало је да буде одбијен!';
END TRY
BEGIN CATCH
    PRINT 'OK — Прекорачење буџета је исправно одбијено: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-17 (негативни тест 2): Промена буџета
-- на износ мањи од трошкова мора бити одбијена
-- Очекивано: Грешка — Нови буџет не може бити мањи од већ остварених трошкова пројекта.
-- пројекат 1 има трошкове
-- 115000, покушавамо да буџет сетујемо на 50000
-- =====================================================
BEGIN TRY
    EXEC spec.upr_PromeniBudzetProjekta
        @idProjekat = 1,
        @noviBudzet = 50000.00;
    PRINT 'ГРЕШКА — Промена је прошла, а требало је да буде одбијена!';
END TRY
BEGIN CATCH
    PRINT 'OK — Буџет мањи од трошкова је исправно одбијен: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-18: Просечна вредност мерења за параметар
-- на локацији
-- Очекивано: Функција враћа просек свих мерења
-- за дати параметар на датој локацији
-- FZ-18 има тест кроз апликацију — опција 10. Просечна вредност мерења на локацији у ИТИ апликацији.
-- =====================================================
SELECT
    l.Naziv                                               AS Lokacija,
    p.Naziv                                               AS Parametar,
    p.JedinicaMere,
    spec.fns_ProsecnaVrednostMerenja(l.IdLokacija,
                                     p.IdParametar)       AS ProsecnaVrednost
FROM impl.tblLokacija  l
-- нема услов спајања али желимо да видимо све могуће комбинације
CROSS JOIN impl.tblParametar p
ORDER BY l.IdLokacija, p.IdParametar;
GO

-- =====================================================
-- TEST FZ-18: Провера ручним израчунавањем
-- Очекивано: Функција и AVG дају исти резултат
-- за локацију 2, параметар 1 (Температура)
-- =====================================================
SELECT
    CAST(AVG(m.Vrednost) AS DECIMAL(12,4))         AS RucniProsek,
    spec.fns_ProsecnaVrednostMerenja(2, 1)          AS FunkcijaVraca,
    CASE
        WHEN CAST(AVG(m.Vrednost) AS DECIMAL(12,4))
           = spec.fns_ProsecnaVrednostMerenja(2, 1)
            THEN 'OK — Вредности се поклапају'
        ELSE 'ГРЕШКА — Вредности се не поклапају!'
    END AS Status
FROM impl.tblMerenje m
JOIN impl.tblUzorak  u ON m.IdUzorak   = u.IdUzorak
WHERE u.IdLokacija   = 2
  AND m.IdParametar  = 1;
GO

-- =====================================================
-- TEST FZ-18: Функција враћа NULL ако нема мерења
-- Очекивано: NULL за локацију 3, параметар 3
-- (Панчићев врх нема мерења aзота)
-- =====================================================
SELECT
    spec.fns_ProsecnaVrednostMerenja(3, 3) AS ProsekBezMerenja,
    CASE
        WHEN spec.fns_ProsecnaVrednostMerenja(3, 3) IS NULL
            THEN 'OK — Функција исправно враћа NULL'
        ELSE 'ГРЕШКА — Очекивали смо NULL!'
    END AS Status;
GO

-- =====================================================
-- TEST FZ-19: Број ангажованих чланова на пројекту
-- Очекивано: Функција враћа број чланова,
-- ако нема ангажовања враћа NULL
-- може се тестирати кроз 10. опцију МН апликације (број ангажовања на порјекту)
-- =====================================================
SELECT
    p.Naziv                                              AS Projekat,
    spec.fns_BrojAngazovanihClanova(p.IdProjekat)        AS BrojClanova
FROM impl.tblProjekat p
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-19: Провера ручним бројањем
-- Очекивано: Функција и COUNT дају исти резултат
-- =====================================================
SELECT
    p.Naziv                                              AS Projekat,
    COUNT(a.IdClan)                                      AS RucniBroj,
    spec.fns_BrojAngazovanihClanova(p.IdProjekat)        AS FunkcijaVraca,
    CASE
        WHEN COUNT(a.IdClan) =
             spec.fns_BrojAngazovanihClanova(p.IdProjekat)
            THEN 'OK — Вредности се поклапају'
        ELSE 'ГРЕШКА — Вредности се не поклапају!'
    END                                                  AS Status
FROM impl.tblProjekat    p
LEFT JOIN impl.tblAngazovanje a ON p.IdProjekat = a.IdProjekat
GROUP BY p.IdProjekat, p.Naziv
ORDER BY p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-19: Функција враћа NULL ако нема ангажовања
-- Очекивано: NULL за пројекат без ангажовања
-- =====================================================
BEGIN TRY
    BEGIN TRANSACTION;

        -- Привремено уносимо пројекат без ангажовања
        INSERT INTO impl.tblProjekat
            (Naziv, DatumOd, Budzet)
        VALUES
            (N'Тест пројекат без ангажовања', '2024-01-01', 100000.00);

        DECLARE @idNovi INT = SCOPE_IDENTITY();

        SELECT
            spec.fns_BrojAngazovanihClanova(@idNovi) AS BrojBezAngazovanja,
            CASE
                WHEN spec.fns_BrojAngazovanihClanova(@idNovi) IS NULL
                    THEN 'OK — Функција исправно враћа NULL'
                ELSE 'ГРЕШКА — Очекивали смо NULL!'
            END AS Status;

    ROLLBACK TRANSACTION;
    PRINT 'Трансакција поништена — подаци враћени.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-20i: Топ 3 локације по броју узорака
-- Очекивано: Ранг листа 3 локације са највише узорака
-- FZ-20 има тест кроз апликацију — опције 5, 6, 7 у MN апликацији приказују све три ранг листе.
-- =====================================================
SELECT *
FROM spec.vw_TOP3_LOKACIJE_UZORCI;
GO

-- =====================================================
-- TEST FZ-20ii: Топ 3 локације по броју научника
-- Очекивано: Ранг листа 3 локације са највише
-- ангажованих научника
-- =====================================================
SELECT *
FROM spec.vw_TOP3_LOKACIJE_NAUCNICI;
GO

-- =====================================================
-- TEST FZ-20iii: Топ 3 локације по укупном трошку
-- Очекивано: Ранг листа 3 локације са највећим
-- укупним трошковима истраживања
-- =====================================================
SELECT *
FROM spec.vw_TOP3_LOKACIJE_TROSKOVI;
GO

-- =====================================================
-- TEST FZ-20: Провера кроз API слој
-- Очекивано: api_mn погледи враћају исте податке
-- као spec пogledi
-- =====================================================
SELECT * FROM api_mn.TOP3_LOKACIJE_UZORCI;
GO

SELECT * FROM api_mn.TOP3_LOKACIJE_NAUCNICI;
GO

SELECT * FROM api_mn.TOP3_LOKACIJE_TROSKOVI;
GO

-- =====================================================
-- TEST FZ-20: Ручна верификација — топ 3 по узорцима
-- Очекивано: Исти резултат као поглед
-- =====================================================
SELECT TOP 3
    l.Naziv        AS Lokacija,
    COUNT(u.IdUzorak) AS BrojUzoraka
FROM impl.tblLokacija l
LEFT JOIN impl.tblUzorak u ON l.IdLokacija = u.IdLokacija
GROUP BY l.IdLokacija, l.Naziv
ORDER BY BrojUzoraka DESC;
GO

-- =====================================================
-- TEST FZ-21: Научници са титулама и пројектима
-- Очекивано: Сви научници са титулама и пројектима
-- на којима су ангажовани
-- FZ-21 има тест кроз апликацију — опција 3. Научници на пројектима у MN апликацији.
-- =====================================================
SELECT *
FROM spec.vw_NAUCNICI_NA_PROJEKTIMA;
GO

-- =====================================================
-- TEST FZ-21: Провера кроз API слој
-- Очекивано: api_mn поглед враћа исте податке
-- =====================================================
SELECT *
FROM api_mn.TIMOVI_NA_PROJEKTIMA;
GO

-- =====================================================
-- TEST FZ-21: Ручна верификација
-- Очекивано: Исти резултат као поглед
-- =====================================================
SELECT
    ct.Ime + N' ' + ct.Prezime AS Naucnik,
    n.Titula,
    p.Naziv                    AS Projekat,
    a.Uloga
FROM impl.tblNaucnik     n
JOIN impl.tblClanTima    ct ON n.IdClan     = ct.IdClan
JOIN impl.tblAngazovanje a  ON ct.IdClan    = a.IdClan
JOIN impl.tblProjekat    p  ON a.IdProjekat = p.IdProjekat
ORDER BY ct.IdClan, p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-21: Логистичари се не приказују
-- Очекивано: Ниједан логистичар у резултату
-- =====================================================
SELECT
    CASE
        WHEN COUNT(*) = 0
            THEN 'OK — Логистичари нису у резултату'
        ELSE 'ГРЕШКА — Логистичари су у резултату!'
    END AS Status
FROM spec.vw_NAUCNICI_NA_PROJEKTIMA v
JOIN impl.tblClanTima ct ON v.Naucnik = ct.Ime + N' ' + ct.Prezime
WHERE ct.Vrsta = N'Логистичар';
GO

-- =====================================================
-- TEST FZ-22: Логистичари и опрема по пројектима
-- Очекивано: Списак логистичара са опремом и
-- пројектима на којима учествују
-- FZ-22 има тест кроз апликацију — опција 4. Преглед опреме у MN апликацији.
-- =====================================================
SELECT *
FROM spec.vw_LOGISTIKA_I_OPREMA;
GO

-- =====================================================
-- TEST FZ-22: Провера кроз API слој
-- Очекивано: api_mn поглед враћа исте податке
-- =====================================================
SELECT *
FROM api_mn.PREGLED_OPREME_PO_PROJEKTIMA;
GO

-- =====================================================
-- TEST FZ-22: Ручна верификација
-- Очекивано: Исти резултат као поглед
-- =====================================================
SELECT
    ct.Ime + N' ' + ct.Prezime AS Logisticar,
    l.KategorijaDozvole,
    l.ZaduzenaOprema,
    p.Naziv                    AS Projekat,
    a.Uloga
FROM impl.tblLogisticar  l
JOIN impl.tblClanTima    ct ON l.IdClan     = ct.IdClan
JOIN impl.tblAngazovanje a  ON ct.IdClan    = a.IdClan
JOIN impl.tblProjekat    p  ON a.IdProjekat = p.IdProjekat
ORDER BY ct.IdClan, p.IdProjekat;
GO

-- =====================================================
-- TEST FZ-22: Научници се не приказују
-- Очекивано: Ниједан научник у резултату
-- =====================================================
SELECT
    CASE
        WHEN COUNT(*) = 0
            THEN 'OK — Научници нису у резултату'
        ELSE 'ГРЕШКА — Научници су у резултату!'
    END AS Status
FROM spec.vw_LOGISTIKA_I_OPREMA v
JOIN impl.tblClanTima ct ON v.Logisticar = ct.Ime + N' ' + ct.Prezime
WHERE ct.Vrsta = N'Научник';
GO

-- =====================================================
-- TEST FZ-23: Критична мерења
-- Очекивано: Узорци чија мерења прелазе дозвољене
-- границе (pH > 8 за воду, Темп > 35°C за воду,
-- Азот > 10 mg/l за земљиште)
-- =====================================================
SELECT *
FROM spec.vw_KRITICNI_UZORCI;
GO

-- =====================================================
-- TEST FZ-23: Провера кроз API слојеве
-- Очекивано: ИТИ API поглед враћа исте узорке
-- =====================================================
SELECT * FROM api_iti.ALARM_KRITICNI_UZORCI;
GO

-- =====================================================
-- TEST FZ-24: Детаљи ангажовања по пројекту
-- Очекивано: За сваки пројекат приказани су чланови,
-- улоге, број узорака и укупан трошак
-- =====================================================
SELECT *
FROM spec.vw_ANGAZOVANJE_DETALJI;
GO

-- =====================================================
-- TEST FZ-24: Провера кроз API слој
-- Очекивано: api_mn поглед враћа исте податке
-- =====================================================
SELECT *
FROM api_mn.ANGAZOVANJE_DETALJI;
GO

-- =====================================================
-- TEST FZ-24: Ручна верификација за пројекат 1
-- Очекивано: Исти резултат као поглед
-- =====================================================
SELECT
    p.Naziv                        AS Projekat,
    ct.Ime + N' ' + ct.Prezime     AS ClanTima,
    ct.Vrsta,
    a.Uloga,
    (SELECT COUNT(*)
     FROM impl.tblUzorak u
     WHERE u.IdProjekat = a.IdProjekat
       AND u.IdClan     = a.IdClan) AS BrojUzoraka,
    (SELECT SUM(t.Iznos)
     FROM impl.tblTrosak t
     WHERE t.IdProjekat = a.IdProjekat
       AND t.IdClan     = a.IdClan) AS UkupanTrosak
FROM impl.tblAngazovanje a
JOIN impl.tblProjekat  p  ON a.IdProjekat = p.IdProjekat
JOIN impl.tblClanTima  ct ON a.IdClan     = ct.IdClan
WHERE a.IdProjekat = 1
ORDER BY ct.IdClan;
GO

-- =====================================================
-- TEST FZ-24: Провера да логистичари имају
-- BrojUzoraka = 0 јер не могу прикупљати узорке
-- Очекивано: Сви логистичари имају BrojUzoraka = 0
-- =====================================================
SELECT
    ct.Ime + N' ' + ct.Prezime AS Logisticar,
    v.BrojUzoraka,
    CASE
        WHEN v.BrojUzoraka = 0
            THEN 'OK — Логистичар нема узорака'
        ELSE 'ГРЕШКА — Логистичар има узорке!'
    END AS Status
FROM spec.vw_ANGAZOVANJE_DETALJI v
JOIN impl.tblClanTima ct
    ON v.ClanTima = ct.Ime + N' ' + ct.Prezime
WHERE ct.Vrsta = N'Логистичар';
GO

-- =====================================================
-- TEST FZ-25: Пројекти преко 80% буџета
-- Очекивано: Пројекат 2 је преко 80% потрошње
-- (785000 / 850000 = 92.4%)
-- =====================================================
SELECT *
FROM spec.vw_PROJEKTI_ALARM_BUDZET;
GO

-- =====================================================
-- TEST FZ-25: Провера кроз API слој
-- Очекивано: api_mn поглед враћа исте податке
-- =====================================================
SELECT *
FROM api_mn.PROJEKTI_STATISTIKA;
GO

-- =====================================================
-- TEST FZ-25: Ручна верификација
-- Очекивано: Само пројекти са потрошњом > 80%
-- =====================================================
SELECT
    p.Naziv                                              AS Projekat,
    p.Budzet,
    p.UkupanTrosak                                       AS Potroseno,
    p.Budzet - ISNULL(p.UkupanTrosak, 0)                 AS Preostalo,
    CAST(ISNULL(p.UkupanTrosak, 0) / p.Budzet * 100
        AS DECIMAL(5,1))                                 AS ProcenatPotrosnje,
    CASE
        WHEN ISNULL(p.UkupanTrosak, 0) / p.Budzet * 100 > 80
            THEN 'ALARM — Преко 80% буџета!'
        ELSE 'OK — У границама буџета'
    END                                                  AS Status
FROM impl.tblProjekat p
ORDER BY ProcenatPotrosnje DESC;
GO

-- =====================================================
-- TEST FZ-25: Промена буџета
-- пројекта 2 на износ већи од трошкова
-- Очекивано: Успешно — буџет се мења на 900000
-- =====================================================
BEGIN TRY
    BEGIN TRANSACTION;

        EXEC spec.upr_PromeniBudzetProjekta
            @idProjekat = 2,
            @noviBudzet = 900000.00;

        SELECT
            p.Naziv,
            p.Budzet,
            p.UkupanTrosak,
            CAST(p.UkupanTrosak / p.Budzet * 100
                AS DECIMAL(5,1)) AS NoviProcenat
        FROM impl.tblProjekat p
        WHERE p.IdProjekat = 2;

        PRINT 'OK — Буџет је успешно промењен.';

    ROLLBACK TRANSACTION;
    PRINT 'Трансакција поништена — подаци враћени.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'ГРЕШКА: ' + ERROR_MESSAGE();
END CATCH;
GO

-- =====================================================
-- TEST FZ-26: Одвојени API слојеви за ITI и MN
-- Очекивано: api_iti и api_mn имају своје објекте
-- Безбедносни слој је
-- верификован на два начина:
--   (1) Доњи SELECT потврђује да сваки API слој
--       садржи тачно своје објекте.
--   (2) C# апликације тестирају приступ у реалном
--       сценарију — покретањем ApplicationITI и
--       покушајем позива api_mn објекта добија се
--       грешка о забрањеном приступу.
-- =====================================================
-- =====================================================
SELECT
    s.name          AS Shema,
    o.name          AS Objekat,
    o.type_desc     AS Tip
FROM sys.objects    o
JOIN sys.schemas    s ON o.schema_id = s.schema_id
WHERE s.name IN ('api_iti', 'api_mn')
ORDER BY s.name, o.type_desc, o.name;
GO
