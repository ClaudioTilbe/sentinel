CREATE PROCEDURE [security].[User_RegisterSuccessfulLogin]
    @Id BIGINT,
    @ExpectedPasswordHash NVARCHAR(512)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ExpectedPasswordHash IS NULL
        OR LEN(TRIM(@ExpectedPasswordHash)) = 0
        THROW 54010, 'Expected password hash is required.', 1;

    DECLARE @CurrentPasswordHash NVARCHAR(512);
    DECLARE @IsEnabled BIT;
    DECLARE @LockoutEndAtUtc DATETIME2(7);
    DECLARE @CurrentUtc DATETIME2(7);
    DECLARE @OwnTransaction BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentPasswordHash = [PasswordHash],
            @IsEnabled = [IsEnabled],
            @LockoutEndAtUtc = [LockoutEndAtUtc]
        FROM [security].[Users]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        SET @CurrentUtc = SYSUTCDATETIME();

        IF @CurrentPasswordHash IS NULL
            THROW 54009, 'User does not exist.', 1;

        IF @IsEnabled = 0
            THROW 54012, 'User account is disabled.', 1;

        IF @LockoutEndAtUtc > @CurrentUtc
            THROW 54013, 'User account is locked out.', 1;

        IF CONVERT(VARBINARY(1024), @CurrentPasswordHash)
            <> CONVERT(VARBINARY(1024), @ExpectedPasswordHash)
            THROW 54011, 'Password has been modified concurrently.', 1;

        UPDATE [security].[Users]
        SET
            [FailedLoginAttempts] = 0,
            [LockoutEndAtUtc] = NULL,
            [LastLoginAtUtc] = @CurrentUtc
        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [UserId],
            @CurrentUtc AS [LastLoginAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        THROW;

    END CATCH;
END;
GO