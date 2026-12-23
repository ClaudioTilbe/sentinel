CREATE PROCEDURE [security].[Role_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 54016, 'Role name is required.', 1;

    SELECT
        [Id],
        [Name],
        [Description],
        [IsSystem],
        [IsEnabled],
        [CreatedAtUtc]
    FROM [security].[Roles]
    WHERE [Name] = @Name;
END;
GO