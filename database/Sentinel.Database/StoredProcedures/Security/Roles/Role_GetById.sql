CREATE PROCEDURE [security].[Role_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Name],
        [Description],
        [IsSystem],
        [IsEnabled],
        [CreatedAtUtc]
    FROM [security].[Roles]
    WHERE [Id] = @Id;
END;
GO