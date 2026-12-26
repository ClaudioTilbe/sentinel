CREATE PROCEDURE [notifications].[Alert_RenewLock]
    @Id BIGINT,
    @LockToken UNIQUEIDENTIFIER,
    @LockDurationSeconds INT = 120
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @LockToken IS NULL
        THROW 58066, 'Alert lock token is required.', 1;

    IF @LockDurationSeconds IS NULL
        OR @LockDurationSeconds NOT BETWEEN 10 AND 86400
        THROW 58064, 'Invalid alert lock duration.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    DECLARE @NewLockedUntilUtc DATETIME2(7) =
        DATEADD(SECOND, @LockDurationSeconds, @NowUtc);

    UPDATE [notifications].[Alerts]

    SET [LockedUntilUtc] =
        CASE
            WHEN [LockedUntilUtc] > @NewLockedUntilUtc
                THEN [LockedUntilUtc]
            ELSE @NewLockedUntilUtc
        END

    OUTPUT
        INSERTED.[Id],
        INSERTED.[LockedUntilUtc]

    WHERE
        [Id] = @Id
        AND [Status] = 1
        AND [LockToken] = @LockToken
        AND [LockedUntilUtc] > SYSUTCDATETIME();

    IF @@ROWCOUNT = 0
        THROW 58067, 'Alert lock is invalid or expired.', 1;
END;
GO