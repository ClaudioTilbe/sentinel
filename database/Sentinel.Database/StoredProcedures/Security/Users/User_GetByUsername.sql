CREATE PROCEDURE [security].[User_GetByUsername]
    @Username NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Username = NULLIF(TRIM(@Username), N'');

    IF @Username IS NULL
        THROW 54001, 'Username is required.', 1;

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
    WHERE [Username] = @Username;
END;
GO