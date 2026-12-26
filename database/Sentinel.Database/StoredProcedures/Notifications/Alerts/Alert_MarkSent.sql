CREATE PROCEDURE [notifications].[Alert_MarkSent]
    @Id BIGINT,
    @LockToken UNIQUEIDENTIFIER,
    @ProviderMessageId NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @LockToken IS NULL
        THROW 58066, 'Alert lock token is required.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    UPDATE [notifications].[Alerts]

    SET
        [Status] = 2,

        [SentAtUtc] =
            CASE
                WHEN @NowUtc < [LastAttemptAtUtc]
                    THEN [LastAttemptAtUtc]
                ELSE @NowUtc
            END,

        [CompletedAtUtc] =
            CASE
                WHEN @NowUtc < [LastAttemptAtUtc]
                    THEN [LastAttemptAtUtc]
                ELSE @NowUtc
            END,

        [ProviderMessageId] = @ProviderMessageId,
        [LastError] = NULL,
        [NextAttemptAtUtc] = NULL,
        [LockToken] = NULL,
        [LockedUntilUtc] = NULL

    OUTPUT
        INSERTED.[Id],
        INSERTED.[Status],
        INSERTED.[AttemptCount],
        INSERTED.[SentAtUtc],
        INSERTED.[CompletedAtUtc],
        INSERTED.[ProviderMessageId]

    WHERE
        [Id] = @Id
        AND [Status] = 1
        AND [LockToken] = @LockToken
        AND [LockedUntilUtc] > SYSUTCDATETIME();

    IF @@ROWCOUNT = 0
        THROW 58067, 'Alert lock is invalid or expired.', 1;
END;
GO