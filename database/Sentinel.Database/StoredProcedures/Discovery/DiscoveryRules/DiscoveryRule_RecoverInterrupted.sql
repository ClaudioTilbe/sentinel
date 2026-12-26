CREATE PROCEDURE [discovery].[DiscoveryRule_RecoverInterrupted]
    @MaxExecutionSeconds INT = 3600,
    @BatchSize INT = 1000,
    @ProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @MaxExecutionSeconds IS NULL
        OR @MaxExecutionSeconds <= 0
        THROW 57019, 'Maximum execution duration must be greater than zero.', 1;

    IF @BatchSize IS NULL
        OR @BatchSize NOT BETWEEN 1 AND 10000
        THROW 57015, 'Batch size must be between 1 and 10000.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    ;WITH InterruptedRules AS
    (
        SELECT TOP (@BatchSize)
            R.[Id],
            R.[Status],
            R.[LastExecutionStartedAtUtc],
            R.[LastExecutionCompletedAtUtc],
            R.[LastError]

        FROM [discovery].[DiscoveryRules] AS R
            WITH (UPDLOCK)

        WHERE
            R.[Status] = 1
            AND R.[LastExecutionStartedAtUtc] IS NOT NULL

            AND
            (
                (
                    @ProxyId IS NULL
                    AND R.[ProxyId] IS NULL
                )
                OR R.[ProxyId] = @ProxyId
            )

            AND DATEDIFF_BIG
            (
                MILLISECOND,
                R.[LastExecutionStartedAtUtc],
                @NowUtc
            ) >= CAST(@MaxExecutionSeconds AS BIGINT) * 1000

        ORDER BY
            R.[LastExecutionStartedAtUtc],
            R.[Id]
    )
    UPDATE InterruptedRules
    SET
        [Status] = 3,
        [LastExecutionCompletedAtUtc] = @NowUtc,
        [LastError] =
            N'Discovery execution exceeded its maximum allowed duration.'

    OUTPUT
        INSERTED.[Id] AS [DiscoveryRuleId],
        DELETED.[LastExecutionStartedAtUtc],
        INSERTED.[LastExecutionCompletedAtUtc],
        INSERTED.[Status],
        INSERTED.[LastError];
END;
GO