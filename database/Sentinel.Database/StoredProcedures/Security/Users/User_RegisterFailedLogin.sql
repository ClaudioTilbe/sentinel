CREATE PROCEDURE [security].[User_RegisterFailedLogin]
    @Id BIGINT,
    @ExpectedPasswordHash NVARCHAR(512),
    @MaxFailedAttempts INT = 5,
    @LockoutDurationSeconds INT = 900
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ExpectedPasswordHash IS NULL
        OR LEN(TRIM(@ExpectedPasswordHash)) = 0
        THROW 54010, 'Expected password hash is required.', 1;

    IF @MaxFailedAttempts IS NULL
        OR @MaxFailedAttempts NOT BETWEEN 1 AND 100
        THROW 54014, 'Maximum failed attempts must be between 1 and 100.', 1;

    IF @LockoutDurationSeconds IS NULL
        OR @LockoutDurationSeconds NOT BETWEEN 1 AND 86400
        THROW 54015, 'Lockout duration must be between 1 and 86400 seconds.', 1;

    DECLARE @CurrentPasswordHash NVARCHAR(512);
    DECLARE @IsEnabled BIT;
    DECLARE @FailedLoginAttempts INT;
    DECLARE @LockoutEndAtUtc DATETIME2(7);
    DECLARE @CurrentUtc DATETIME2(7);

    DECLARE @Applied BIT = 0;
    DECLARE @IsLockedOut BIT = 0;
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
            @FailedLoginAttempts = [FailedLoginAttempts],
            @LockoutEndAtUtc = [LockoutEndAtUtc]
        FROM [security].[Users]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @Id;

        SET @CurrentUtc = SYSUTCDATETIME();

        IF @CurrentPasswordHash IS NULL
            THROW 54009, 'User does not exist.', 1;

        SET @IsLockedOut =
            CASE
                WHEN @LockoutEndAtUtc > @CurrentUtc THEN 1
                ELSE 0
            END;

        -- Ignore failed attempts for disabled or locked accounts,
        -- or when the password has changed concurrently.
        IF @IsEnabled = 1
            AND @IsLockedOut = 0
            AND CONVERT(VARBINARY(1024), @CurrentPasswordHash)
                = CONVERT(VARBINARY(1024), @ExpectedPasswordHash)
        BEGIN

            -- Reset the counter after an expired lockout.
            IF @LockoutEndAtUtc IS NOT NULL
                AND @LockoutEndAtUtc <= @CurrentUtc
            BEGIN
                SET @FailedLoginAttempts = 0;
                SET @LockoutEndAtUtc = NULL;
            END;

            -- Prevent integer overflow.
            SET @FailedLoginAttempts =
                CASE
                    WHEN @FailedLoginAttempts < 2147483647
                        THEN @FailedLoginAttempts + 1
                    ELSE 2147483647
                END;

            IF @FailedLoginAttempts >= @MaxFailedAttempts
            BEGIN
                SET @LockoutEndAtUtc =
                    DATEADD
                    (
                        SECOND,
                        @LockoutDurationSeconds,
                        @CurrentUtc
                    );

                SET @IsLockedOut = 1;
            END;

            UPDATE [security].[Users]
            SET
                [FailedLoginAttempts] = @FailedLoginAttempts,
                [LockoutEndAtUtc] = @LockoutEndAtUtc
            WHERE [Id] = @Id;

            SET @Applied = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [UserId],
            @Applied AS [Applied],
            @FailedLoginAttempts AS [FailedLoginAttempts],
            @IsLockedOut AS [IsLockedOut],
            @LockoutEndAtUtc AS [LockoutEndAtUtc];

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