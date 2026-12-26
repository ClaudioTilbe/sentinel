CREATE PROCEDURE [topology].[MapLink_Validate]
    @NetworkMapId BIGINT,
    @SourceNodeId BIGINT,
    @TargetNodeId BIGINT,
    @LinkType INT,
    @LineStyle INT,
    @LineWidth DECIMAL(6,2),
    @SourceNetworkInterfaceId BIGINT = NULL,
    @TargetNetworkInterfaceId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @CapacityBps BIGINT = NULL,
    @StyleJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF XACT_STATE() <> 1
        THROW 59063, 'Map link validation requires an active transaction.', 1;

    IF @SourceNodeId IS NULL
        OR @TargetNodeId IS NULL
        OR @SourceNodeId = @TargetNodeId
        THROW 59064, 'Invalid map link endpoints.', 1;

    IF @SourceNetworkInterfaceId IS NOT NULL
        AND @SourceNetworkInterfaceId = @TargetNetworkInterfaceId
        THROW 59065, 'Map link interfaces must be different.', 1;

    IF @LinkType IS NULL OR @LinkType NOT BETWEEN 1 AND 6
        THROW 59066, 'Invalid map link type.', 1;

    IF @LineStyle IS NULL OR @LineStyle NOT BETWEEN 1 AND 3
        THROW 59067, 'Invalid map link line style.', 1;

    IF @LineWidth IS NULL OR @LineWidth NOT BETWEEN 0.1 AND 100
        THROW 59068, 'Invalid map link line width.', 1;

    IF @CapacityBps IS NOT NULL AND @CapacityBps <= 0
        THROW 59069, 'Invalid map link capacity.', 1;

    IF @StyleJson IS NOT NULL AND ISJSON(@StyleJson) <> 1
        THROW 59070, 'Invalid map link style JSON.', 1;

    DECLARE @SourceHostId BIGINT;
    DECLARE @TargetHostId BIGINT;
    DECLARE @SourceNodeType INT;
    DECLARE @TargetNodeType INT;

    ------------------------------------------------------------
    -- Validate source node.
    ------------------------------------------------------------

    SELECT
        @SourceHostId = [HostId],
        @SourceNodeType = [NodeType]

    FROM [topology].[MapNodes] WITH (HOLDLOCK)

    WHERE
        [Id] = @SourceNodeId
        AND [NetworkMapId] = @NetworkMapId;

    IF @SourceNodeType IS NULL
        THROW 59071, 'Source map node does not exist.', 1;

    ------------------------------------------------------------
    -- Validate target node.
    ------------------------------------------------------------

    SELECT
        @TargetHostId = [HostId],
        @TargetNodeType = [NodeType]

    FROM [topology].[MapNodes] WITH (HOLDLOCK)

    WHERE
        [Id] = @TargetNodeId
        AND [NetworkMapId] = @NetworkMapId;

    IF @TargetNodeType IS NULL
        THROW 59072, 'Target map node does not exist.', 1;

    ------------------------------------------------------------
    -- Validate source network interface.
    ------------------------------------------------------------

    IF @SourceNetworkInterfaceId IS NOT NULL
    BEGIN

        IF @SourceNodeType <> 1
            OR NOT EXISTS
            (
                SELECT 1
                FROM [topology].[NetworkInterfaces] WITH (HOLDLOCK)
                WHERE
                    [Id] = @SourceNetworkInterfaceId
                    AND [HostId] = @SourceHostId
            )
            THROW 59073, 'Invalid source network interface.', 1;

    END;

    ------------------------------------------------------------
    -- Validate target network interface.
    ------------------------------------------------------------

    IF @TargetNetworkInterfaceId IS NOT NULL
    BEGIN

        IF @TargetNodeType <> 1
            OR NOT EXISTS
            (
                SELECT 1
                FROM [topology].[NetworkInterfaces] WITH (HOLDLOCK)
                WHERE
                    [Id] = @TargetNetworkInterfaceId
                    AND [HostId] = @TargetHostId
            )
            THROW 59074, 'Invalid target network interface.', 1;

    END;

    ------------------------------------------------------------
    -- Validate trigger.
    ------------------------------------------------------------

    IF @TriggerId IS NOT NULL
    BEGIN

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers] WITH (HOLDLOCK)
            WHERE [Id] = @TriggerId
        )
            THROW 59075, 'Map link trigger does not exist.', 1;

        IF NOT EXISTS
        (
            SELECT 1

            FROM [monitoring].[TriggerItems] AS TI
                WITH (HOLDLOCK)

            INNER JOIN [monitoring].[Items] AS I
                WITH (HOLDLOCK)
                ON I.[Id] = TI.[ItemId]

            WHERE
                TI.[TriggerId] = @TriggerId
                AND
                (
                    I.[HostId] = @SourceHostId
                    OR I.[HostId] = @TargetHostId
                )
        )
            THROW 59076, 'Trigger is unrelated to map link endpoints.', 1;

    END;
END;
GO