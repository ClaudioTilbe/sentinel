CREATE TABLE [notifications].[ActionConditions]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [ActionId] BIGINT NOT NULL,
    [ConditionType] INT NOT NULL,
    [Operator] INT NOT NULL,
    [SeverityValue] INT NULL,
    [HostId] BIGINT NULL,
    [HostGroupId] BIGINT NULL,
    [TriggerId] BIGINT NULL,
    [TextValue] NVARCHAR(512) NULL,

    CONSTRAINT [PK_ActionConditions]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_ActionConditions_Actions]
        FOREIGN KEY ([ActionId])
        REFERENCES [notifications].[Actions] ([Id]),

    CONSTRAINT [FK_ActionConditions_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_ActionConditions_HostGroups]
        FOREIGN KEY ([HostGroupId])
        REFERENCES [monitoring].[HostGroups] ([Id]),

    CONSTRAINT [FK_ActionConditions_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [CK_ActionConditions_ConditionType]
        CHECK ([ConditionType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_ActionConditions_Operator]
        CHECK ([Operator] IN (1, 2, 3, 4, 5, 6)),

    CONSTRAINT [CK_ActionConditions_SeverityValue]
        CHECK (
            [SeverityValue] IS NULL
            OR [SeverityValue] IN (1, 2, 3, 4, 5)
        ),

    CONSTRAINT [CK_ActionConditions_ValueConsistency]
        CHECK (
            (
                [ConditionType] = 1
                AND [SeverityValue] IS NOT NULL
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [TriggerId] IS NULL
                AND [TextValue] IS NULL
            )
            OR
            (
                [ConditionType] = 2
                AND [SeverityValue] IS NULL
                AND [HostId] IS NOT NULL
                AND [HostGroupId] IS NULL
                AND [TriggerId] IS NULL
                AND [TextValue] IS NULL
            )
            OR
            (
                [ConditionType] = 3
                AND [SeverityValue] IS NULL
                AND [HostId] IS NULL
                AND [HostGroupId] IS NOT NULL
                AND [TriggerId] IS NULL
                AND [TextValue] IS NULL
            )
            OR
            (
                [ConditionType] = 4
                AND [SeverityValue] IS NULL
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [TriggerId] IS NOT NULL
                AND [TextValue] IS NULL
            )
            OR
            (
                [ConditionType] = 5
                AND [SeverityValue] IS NULL
                AND [HostId] IS NULL
                AND [HostGroupId] IS NULL
                AND [TriggerId] IS NULL
                AND [TextValue] IS NOT NULL
                AND LEN(TRIM([TextValue])) > 0
            )
        ),

    CONSTRAINT [CK_ActionConditions_OperatorCompatibility]
        CHECK (
            (
                [ConditionType] = 1
                AND [Operator] IN (1, 2, 3, 4)
            )
            OR
            (
                [ConditionType] IN (2, 3, 4)
                AND [Operator] IN (1, 2)
            )
            OR
            (
                [ConditionType] = 5
                AND [Operator] IN (1, 2, 5, 6)
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_ActionConditions_ActionId]
    ON [notifications].[ActionConditions] ([ActionId]);
GO

CREATE NONCLUSTERED INDEX [IX_ActionConditions_HostId]
    ON [notifications].[ActionConditions] ([HostId])
    WHERE [HostId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_ActionConditions_HostGroupId]
    ON [notifications].[ActionConditions] ([HostGroupId])
    WHERE [HostGroupId] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_ActionConditions_TriggerId]
    ON [notifications].[ActionConditions] ([TriggerId])
    WHERE [TriggerId] IS NOT NULL;
GO