CREATE PROCEDURE [templates].[HostTemplate_Materialize]
    @HostId BIGINT,
    @TemplateId BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF XACT_STATE() <> 1
        THROW 55008, 'An active committable transaction is required.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [templates].[Templates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @TemplateId
    )
        THROW 55007, 'Template does not exist.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[Hosts]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @HostId
    )
        THROW 51006, 'Host does not exist.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [templates].[HostTemplates]
            WITH (UPDLOCK, HOLDLOCK)
        WHERE
            [HostId] = @HostId
            AND [TemplateId] = @TemplateId
    )
        THROW 55043, 'Host template association does not exist.', 1;

    ------------------------------------------------------------
    -- 1. Validate item key conflicts.
    ------------------------------------------------------------

    IF EXISTS
    (
        SELECT 1
        FROM [templates].[TemplateItems] AS TI

        INNER JOIN [monitoring].[Items] AS I
            WITH (UPDLOCK, HOLDLOCK)
            ON I.[HostId] = @HostId
            AND I.[Key] = TI.[Key]

        WHERE
            TI.[TemplateId] = @TemplateId
            AND
            (
                I.[TemplateId] IS NULL
                OR I.[TemplateId] <> @TemplateId
                OR I.[TemplateItemId] IS NULL
                OR I.[TemplateItemId] <> TI.[Id]
            )
    )
        THROW 55044, 'Template item key conflicts with an existing host item.', 1;

    ------------------------------------------------------------
    -- 2. Resolve interfaces for new items.
    ------------------------------------------------------------

    DECLARE @ResolvedInterfaces TABLE
    (
        [TemplateItemId] BIGINT NOT NULL PRIMARY KEY,
        [ItemType] INT NOT NULL,
        [HostInterfaceId] BIGINT NULL,
        [CompatibleCount] BIGINT NOT NULL
    );

    INSERT INTO @ResolvedInterfaces
    (
        [TemplateItemId],
        [ItemType],
        [HostInterfaceId],
        [CompatibleCount]
    )
    SELECT
        TI.[Id],
        TI.[ItemType],

        CASE
            WHEN TI.[ItemType] = 3 THEN NULL
            WHEN HI.[PrimaryInterfaceId] IS NOT NULL
                THEN HI.[PrimaryInterfaceId]
            WHEN HI.[CompatibleCount] = 1
                THEN HI.[SingleInterfaceId]
            ELSE NULL
        END,

        HI.[CompatibleCount]

    FROM [templates].[TemplateItems] AS TI

    OUTER APPLY
    (
        SELECT
            COUNT_BIG(*) AS [CompatibleCount],

            MAX
            (
                CASE
                    WHEN H.[IsPrimary] = 1
                    THEN H.[Id]
                END
            ) AS [PrimaryInterfaceId],

            MIN(H.[Id]) AS [SingleInterfaceId]

        FROM [monitoring].[HostInterfaces] AS H
            WITH (HOLDLOCK)
        WHERE
            H.[HostId] = @HostId
            AND H.[InterfaceType] = TI.[ItemType]
    ) AS HI

    WHERE
        TI.[TemplateId] = @TemplateId
        AND NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Items] AS I
            WHERE
                I.[HostId] = @HostId
                AND I.[TemplateItemId] = TI.[Id]
        );

    IF EXISTS
    (
        SELECT 1
        FROM @ResolvedInterfaces
        WHERE
            [ItemType] <> 3
            AND [CompatibleCount] = 0
    )
        THROW 55045, 'A required host interface does not exist.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM @ResolvedInterfaces
        WHERE
            [ItemType] <> 3
            AND [CompatibleCount] > 1
            AND [HostInterfaceId] IS NULL
    )
        THROW 55046, 'Multiple compatible interfaces exist without a primary interface.', 1;

    ------------------------------------------------------------
    -- 3. Validate existing materialized items.
    ------------------------------------------------------------

    IF EXISTS
    (
        SELECT 1
        FROM [monitoring].[Items] AS I

        INNER JOIN [templates].[TemplateItems] AS TI
            ON TI.[TemplateId] = I.[TemplateId]
            AND TI.[Id] = I.[TemplateItemId]

        LEFT JOIN [monitoring].[HostInterfaces] AS HI
            WITH (HOLDLOCK)
            ON HI.[HostId] = I.[HostId]
            AND HI.[Id] = I.[HostInterfaceId]

        WHERE
            I.[HostId] = @HostId
            AND I.[TemplateId] = @TemplateId
            AND
            (
                I.[ItemType] <> TI.[ItemType]
                OR I.[ValueType] <> TI.[ValueType]
                OR CONVERT(VARBINARY(MAX), I.[Key])
                    <> CONVERT(VARBINARY(MAX), TI.[Key])
                OR
                (
                    TI.[ItemType] <> 3
                    AND I.[HostInterfaceId] IS NULL
                )
                OR
                (
                    I.[HostInterfaceId] IS NOT NULL
                    AND
                    (
                        HI.[Id] IS NULL
                        OR HI.[InterfaceType] <> TI.[ItemType]
                    )
                )
            )
    )
        THROW 55047, 'An existing inherited item has an incompatible configuration.', 1;

    ------------------------------------------------------------
    -- 4. Insert missing monitoring items.
    ------------------------------------------------------------

    INSERT INTO [monitoring].[Items]
    (
        [HostId],
        [HostInterfaceId],
        [TemplateId],
        [TemplateItemId],
        [Name],
        [Key],
        [ItemType],
        [ValueType],
        [ParametersJson],
        [Unit],
        [IntervalSeconds],
        [TimeoutSeconds],
        [HistoryRetentionDays],
        [IsEnabled]
    )
    SELECT
        @HostId,
        RI.[HostInterfaceId],
        @TemplateId,
        TI.[Id],
        TI.[Name],
        TI.[Key],
        TI.[ItemType],
        TI.[ValueType],
        TI.[ParametersJson],
        TI.[Unit],
        TI.[IntervalSeconds],
        TI.[TimeoutSeconds],
        TI.[HistoryRetentionDays],
        TI.[IsEnabled]

    FROM [templates].[TemplateItems] AS TI

    INNER JOIN @ResolvedInterfaces AS RI
        ON RI.[TemplateItemId] = TI.[Id]

    WHERE TI.[TemplateId] = @TemplateId;

    ------------------------------------------------------------
    -- 5. Update existing monitoring items.
    ------------------------------------------------------------

    UPDATE I
    SET
        I.[Name] = TI.[Name],
        I.[ParametersJson] = TI.[ParametersJson],
        I.[Unit] = TI.[Unit],
        I.[IntervalSeconds] = TI.[IntervalSeconds],
        I.[TimeoutSeconds] = TI.[TimeoutSeconds],
        I.[HistoryRetentionDays] = TI.[HistoryRetentionDays],
        I.[IsEnabled] = TI.[IsEnabled]

    FROM [monitoring].[Items] AS I

    INNER JOIN [templates].[TemplateItems] AS TI
        ON TI.[TemplateId] = I.[TemplateId]
        AND TI.[Id] = I.[TemplateItemId]

    WHERE
        I.[HostId] = @HostId
        AND I.[TemplateId] = @TemplateId
        AND EXISTS
        (
            SELECT
                CONVERT(VARBINARY(MAX), I.[Name]),
                CONVERT(VARBINARY(MAX), I.[ParametersJson]),
                CONVERT(VARBINARY(MAX), I.[Unit]),
                I.[IntervalSeconds],
                I.[TimeoutSeconds],
                I.[HistoryRetentionDays],
                I.[IsEnabled]

            EXCEPT

            SELECT
                CONVERT(VARBINARY(MAX), TI.[Name]),
                CONVERT(VARBINARY(MAX), TI.[ParametersJson]),
                CONVERT(VARBINARY(MAX), TI.[Unit]),
                TI.[IntervalSeconds],
                TI.[TimeoutSeconds],
                TI.[HistoryRetentionDays],
                TI.[IsEnabled]
        );

    ------------------------------------------------------------
    -- 6. Validate template trigger dependencies.
    ------------------------------------------------------------

    IF EXISTS
    (
        SELECT 1
        FROM [templates].[TemplateTriggers] AS TT
        WHERE
            TT.[TemplateId] = @TemplateId
            AND TT.[IsEnabled] = 1
            AND NOT EXISTS
            (
                SELECT 1
                FROM [templates].[TemplateTriggerItems] AS TTI
                WHERE
                    TTI.[TemplateId] = @TemplateId
                    AND TTI.[TemplateTriggerId] = TT.[Id]
            )
    )
        THROW 55034, 'Template trigger must have at least one item.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM [templates].[TemplateTriggerItems] AS TTI

        INNER JOIN [templates].[TemplateItems] AS TI
            ON TI.[TemplateId] = TTI.[TemplateId]
            AND TI.[Id] = TTI.[TemplateItemId]

        WHERE
            TTI.[TemplateId] = @TemplateId
            AND TI.[ValueType] = 4
    )
        THROW 55035, 'Text items are not supported by numeric triggers.', 1;

    ------------------------------------------------------------
    -- 7. Insert missing monitoring triggers.
    ------------------------------------------------------------

    INSERT INTO [monitoring].[Triggers]
    (
        [HostId],
        [TemplateId],
        [TemplateTriggerId],
        [Name],
        [Severity],
        [Operator],
        [Aggregation],
        [Threshold],
        [RecoveryThreshold],
        [EvaluationWindowSeconds],
        [IsEnabled]
    )
    SELECT
        @HostId,
        @TemplateId,
        TT.[Id],
        TT.[Name],
        TT.[Severity],
        TT.[Operator],
        TT.[Aggregation],
        TT.[Threshold],
        TT.[RecoveryThreshold],
        TT.[EvaluationWindowSeconds],
        0

    FROM [templates].[TemplateTriggers] AS TT

    WHERE
        TT.[TemplateId] = @TemplateId
        AND NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Triggers] AS T
            WHERE
                T.[HostId] = @HostId
                AND T.[TemplateTriggerId] = TT.[Id]
        );

    ------------------------------------------------------------
    -- 8. Update existing monitoring triggers.
    ------------------------------------------------------------

    UPDATE T
    SET
        T.[Name] = TT.[Name],
        T.[Severity] = TT.[Severity],
        T.[Operator] = TT.[Operator],
        T.[Aggregation] = TT.[Aggregation],
        T.[Threshold] = TT.[Threshold],
        T.[RecoveryThreshold] = TT.[RecoveryThreshold],
        T.[EvaluationWindowSeconds] = TT.[EvaluationWindowSeconds]

    FROM [monitoring].[Triggers] AS T

    INNER JOIN [templates].[TemplateTriggers] AS TT
        ON TT.[TemplateId] = T.[TemplateId]
        AND TT.[Id] = T.[TemplateTriggerId]

    WHERE
        T.[HostId] = @HostId
        AND T.[TemplateId] = @TemplateId
        AND EXISTS
        (
            SELECT
                CONVERT(VARBINARY(MAX), T.[Name]),
                T.[Severity],
                T.[Operator],
                T.[Aggregation],
                T.[Threshold],
                T.[RecoveryThreshold],
                T.[EvaluationWindowSeconds]

            EXCEPT

            SELECT
                CONVERT(VARBINARY(MAX), TT.[Name]),
                TT.[Severity],
                TT.[Operator],
                TT.[Aggregation],
                TT.[Threshold],
                TT.[RecoveryThreshold],
                TT.[EvaluationWindowSeconds]
        );

    ------------------------------------------------------------
    -- 9. Resolve materialized trigger-item relationships.
    ------------------------------------------------------------

    DECLARE @DesiredTriggerItems TABLE
    (
        [TriggerId] BIGINT NOT NULL,
        [ItemId] BIGINT NOT NULL,

        PRIMARY KEY
        (
            [TriggerId],
            [ItemId]
        )
    );

    INSERT INTO @DesiredTriggerItems
    (
        [TriggerId],
        [ItemId]
    )
    SELECT
        T.[Id],
        I.[Id]

    FROM [templates].[TemplateTriggerItems] AS TTI

    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[HostId] = @HostId
        AND T.[TemplateId] = TTI.[TemplateId]
        AND T.[TemplateTriggerId] = TTI.[TemplateTriggerId]

    INNER JOIN [monitoring].[Items] AS I
        ON I.[HostId] = @HostId
        AND I.[TemplateId] = TTI.[TemplateId]
        AND I.[TemplateItemId] = TTI.[TemplateItemId]

    WHERE TTI.[TemplateId] = @TemplateId;

    IF
    (
        SELECT COUNT_BIG(*)
        FROM @DesiredTriggerItems
    )
    <>
    (
        SELECT COUNT_BIG(*)
        FROM [templates].[TemplateTriggerItems]
        WHERE [TemplateId] = @TemplateId
    )
        THROW 55048, 'Unable to resolve all template trigger item relationships.', 1;

    ------------------------------------------------------------
    -- 10. Insert missing trigger-item relationships.
    ------------------------------------------------------------

    INSERT INTO [monitoring].[TriggerItems]
    (
        [TriggerId],
        [ItemId]
    )
    SELECT
        DTI.[TriggerId],
        DTI.[ItemId]
    FROM @DesiredTriggerItems AS DTI

    WHERE NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[TriggerItems] AS TI
            WITH (UPDLOCK, HOLDLOCK)
        WHERE
            TI.[TriggerId] = DTI.[TriggerId]
            AND TI.[ItemId] = DTI.[ItemId]
    );

    ------------------------------------------------------------
    -- 11. Remove obsolete trigger-item relationships.
    ------------------------------------------------------------

    DELETE TI
    FROM [monitoring].[TriggerItems] AS TI

    INNER JOIN [monitoring].[Triggers] AS T
        ON T.[Id] = TI.[TriggerId]

    WHERE
        T.[HostId] = @HostId
        AND T.[TemplateId] = @TemplateId
        AND NOT EXISTS
        (
            SELECT 1
            FROM @DesiredTriggerItems AS DTI
            WHERE
                DTI.[TriggerId] = TI.[TriggerId]
                AND DTI.[ItemId] = TI.[ItemId]
        );

    ------------------------------------------------------------
    -- 12. Synchronize trigger enabled status.
    ------------------------------------------------------------

    UPDATE T
    SET
        T.[IsEnabled] = TT.[IsEnabled]

    FROM [monitoring].[Triggers] AS T

    INNER JOIN [templates].[TemplateTriggers] AS TT
        ON TT.[TemplateId] = T.[TemplateId]
        AND TT.[Id] = T.[TemplateTriggerId]

    WHERE
        T.[HostId] = @HostId
        AND T.[TemplateId] = @TemplateId
        AND T.[IsEnabled] <> TT.[IsEnabled];

END;
GO