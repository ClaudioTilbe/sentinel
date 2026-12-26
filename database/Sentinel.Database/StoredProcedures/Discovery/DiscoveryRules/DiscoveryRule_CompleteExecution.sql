CREATE PROCEDURE [discovery].[DiscoveryRule_CompleteExecution]
    @Id BIGINT,
    @ExecutionStartedAtUtc DATETIME2(7),
    @SourceProxyId BIGINT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ExecutionStartedAtUtc IS NULL
        THROW 57017, 'Execution start timestamp is required.', 1;

    DECLARE @NowUtc DATETIME2(7) =
        SYSUTCDATETIME();

    DECLARE @CompletedAtUtc DATETIME2(7) =
        CASE
            WHEN @NowUtc < @ExecutionStartedAtUtc
                THEN @ExecutionStartedAtUtc
            ELSE @NowUtc
        END;

    UPDATE R
    SET
        [Status] = 2,
        [LastExecutionCompletedAtUtc] = @CompletedAtUtc,
        [LastSuccessfulExecutionAtUtc] = @CompletedAtUtc,
        [LastError] = NULL

    FROM [discovery].[DiscoveryRules] AS R

    WHERE
        R.[Id] = @Id
        AND R.[Status] = 1
        AND R.[LastExecutionStartedAtUtc] = @ExecutionStartedAtUtc

        AND
        (
            (
                R.[ProxyId] IS NULL
                AND @SourceProxyId IS NULL
            )
            OR R.[ProxyId] = @SourceProxyId
        );

    DECLARE @Applied BIT =
        CASE
            WHEN @@ROWCOUNT > 0 THEN 1
            ELSE 0
        END;

    SELECT
        @Id AS [Id],
        @Applied AS [Applied],

        CASE
            WHEN @Applied = 1 THEN @CompletedAtUtc
            ELSE NULL
        END AS [ExecutionCompletedAtUtc];
END;
GO