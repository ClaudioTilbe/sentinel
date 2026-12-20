CREATE PROCEDURE [security].[User_Unlock]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    UPDATE [security].[Users]
    SET
        [UpdatedAtUtc] =
            CASE
                WHEN [FailedLoginAttempts] <> 0
                    OR [LockoutEndAtUtc] IS NOT NULL
                    THEN SYSUTCDATETIME()
                ELSE [UpdatedAtUtc]
            END,

        [FailedLoginAttempts] = 0,
        [LockoutEndAtUtc] = NULL

    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 54009, 'User does not exist.', 1;
END;
GO