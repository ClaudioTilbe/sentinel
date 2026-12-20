CREATE PROCEDURE [security].[User_UpdatePassword]
    @Id BIGINT,
    @PasswordHash NVARCHAR(512),
    @ExpectedPasswordHash NVARCHAR(512)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @PasswordHash IS NULL
        OR LEN(TRIM(@PasswordHash)) = 0
        THROW 54004, 'Password hash is required.', 1;

    IF @ExpectedPasswordHash IS NULL
        OR LEN(TRIM(@ExpectedPasswordHash)) = 0
        THROW 54010, 'Expected password hash is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @CurrentPasswordHash NVARCHAR(512);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentPasswordHash = [PasswordHash]
        FROM [security].[Users]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        IF @CurrentPasswordHash IS NULL
            THROW 54009, 'User does not exist.', 1;

        IF CONVERT(VARBINARY(1024), @CurrentPasswordHash)
            <> CONVERT(VARBINARY(1024), @ExpectedPasswordHash)
            THROW 54011, 'Password has been modified concurrently.', 1;

        UPDATE [security].[Users]
        SET
            [PasswordHash] = @PasswordHash,
            [UpdatedAtUtc] = SYSUTCDATETIME()
        WHERE [Id] = @Id;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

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