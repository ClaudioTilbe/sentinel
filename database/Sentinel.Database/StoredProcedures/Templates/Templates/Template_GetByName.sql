CREATE PROCEDURE [templates].[Template_GetByName]
    @Name NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 55001, 'Template name is required.', 1;

    SELECT
        [Id],
        [Name],
        [DisplayName],
        [Description],
        [Version],
        [IsEnabled],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [templates].[Templates]
    WHERE [Name] = @Name;
END;
GO