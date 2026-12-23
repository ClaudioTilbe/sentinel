CREATE PROCEDURE [security].[Permission_GetByCode]
    @Code NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Code = NULLIF(TRIM(@Code), N'');

    IF @Code IS NULL
        THROW 54021, 'Permission code is required.', 1;

    SELECT
        [Id],
        [Code],
        [Name],
        [Description],
        [Module]
    FROM [security].[Permissions]
    WHERE [Code] = @Code;
END;
GO