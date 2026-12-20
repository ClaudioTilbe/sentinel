CREATE PROCEDURE [security].[User_GetByEmail]
    @Email NVARCHAR(254)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Email = NULLIF(TRIM(@Email), N'');

    IF @Email IS NULL
        THROW 54002, 'Email is required.', 1;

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
    WHERE [Email] = @Email;
END;
GO