CREATE PROCEDURE [security].[User_GetForAuthentication]
    @Username NVARCHAR(128)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Username = NULLIF(TRIM(@Username), N'');

    IF @Username IS NULL
        THROW 54001, 'Username is required.', 1;

    DECLARE @CurrentUtc DATETIME2(7) =
        SYSUTCDATETIME();

    SELECT
        [Id],
        [Username],
        [PasswordHash],
        [IsEnabled],
        [FailedLoginAttempts],
        [LockoutEndAtUtc],

        CAST
        (
            CASE
                WHEN [LockoutEndAtUtc] > @CurrentUtc THEN 1
                ELSE 0
            END
            AS BIT
        ) AS [IsLockedOut]

    FROM [security].[Users]
    WHERE [Username] = @Username;
END;
GO