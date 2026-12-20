CREATE PROCEDURE [security].[User_GetById]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        [Id],
        [Username],
        [Email],
        [DisplayName],
        [IsEnabled],
        [FailedLoginAttempts],
        [LockoutEndAtUtc],
        [LastLoginAtUtc],
        [CreatedAtUtc],
        [UpdatedAtUtc]
    FROM [security].[Users]
    WHERE [Id] = @Id;
END;
GO