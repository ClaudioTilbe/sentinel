CREATE PROCEDURE [notifications].[Alert_MarkFailed]
    @Id BIGINT,
    @LockToken UNIQUEIDENTIFIER,
    @Error NVARCHAR(2048),
    @IsRetryable BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @LockToken IS NULL
        THROW 58066, 'Alert lock token is required.', 1;

    IF @Error IS NULL OR LEN(TRIM(@Error)) = 0
        THROW 58068, 'Alert error message is required.', 1;

    IF @IsRetryable IS NULL
        THROW 58069, 'Alert retryable flag is required.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    UPDATE [notifications].[Alerts]

    SET
        [Status] =
            CASE
                WHEN @IsRetryable = 1
                    AND [AttemptCount] < [MaxAttempts]
                    THEN 4
                ELSE 3
            END,

        [NextAttemptAtUtc] =
            CASE
                WHEN @IsRetryable = 1
                    AND [AttemptCount] < [MaxAttempts]
                THEN DATEADD
                (
                    SECOND,
                    [RetryIntervalSeconds],
                    CASE
                        WHEN @NowUtc < [LastAttemptAtUtc]
                            THEN [LastAttemptAtUtc]
                        ELSE @NowUtc
                    END
                )
                ELSE NULL
            END,

        [CompletedAtUtc] =
            CASE
                WHEN @IsRetryable = 1
                    AND [AttemptCount] < [MaxAttempts]
                    THEN NULL
                ELSE
                    CASE
                        WHEN @NowUtc < [LastAttemptAtUtc]
                            THEN [LastAttemptAtUtc]
                        ELSE @NowUtc
                    END
            END,

        [LastError] = @Error,
        [LockToken] = NULL,
        [LockedUntilUtc] = NULL

    OUTPUT
        INSERTED.[Id],
        INSERTED.[Status],
        INSERTED.[AttemptCount],
        INSERTED.[MaxAttempts],
        INSERTED.[NextAttemptAtUtc],
        INSERTED.[CompletedAtUtc],
        INSERTED.[LastError]

    WHERE
        [Id] = @Id
        AND [Status] = 1
        AND [LockToken] = @LockToken
        AND [LockedUntilUtc] > SYSUTCDATETIME();

    IF @@ROWCOUNT = 0
        THROW 58067, 'Alert lock is invalid or expired.', 1;
END;
GO