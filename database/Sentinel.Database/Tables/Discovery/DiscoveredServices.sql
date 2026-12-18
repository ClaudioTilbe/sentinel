CREATE TABLE [discovery].[DiscoveredServices]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [DiscoveryRuleId] BIGINT NOT NULL,
    [DiscoveredHostId] BIGINT NOT NULL,
    [DiscoveryCheckId] BIGINT NOT NULL,
    [ServiceName] NVARCHAR(128) NULL,
    [ServiceValue] NVARCHAR(2048) NULL,

    [Status] INT NOT NULL
        CONSTRAINT [DF_DiscoveredServices_Status]
        DEFAULT (0),

    [ConsecutiveFailures] INT NOT NULL
        CONSTRAINT [DF_DiscoveredServices_ConsecutiveFailures]
        DEFAULT (0),

    [FirstSeenAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_DiscoveredServices_FirstSeenAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [LastSeenAtUtc] DATETIME2(7) NOT NULL,
    [LastCheckedAtUtc] DATETIME2(7) NOT NULL,
    [LastStatusChangeAtUtc] DATETIME2(7) NULL,
    [LastError] NVARCHAR(2048) NULL,

    CONSTRAINT [PK_DiscoveredServices]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_DiscoveredServices_DiscoveredHosts]
        FOREIGN KEY ([DiscoveryRuleId], [DiscoveredHostId])
        REFERENCES [discovery].[DiscoveredHosts]
        (
            [DiscoveryRuleId],
            [Id]
        ),

    CONSTRAINT [FK_DiscoveredServices_DiscoveryChecks]
        FOREIGN KEY ([DiscoveryRuleId], [DiscoveryCheckId])
        REFERENCES [discovery].[DiscoveryChecks]
        (
            [DiscoveryRuleId],
            [Id]
        ),

    CONSTRAINT [UQ_DiscoveredServices_HostId_CheckId]
        UNIQUE ([DiscoveredHostId], [DiscoveryCheckId]),

    CONSTRAINT [CK_DiscoveredServices_Status]
        CHECK ([Status] IN (0, 1, 2)),

    CONSTRAINT [CK_DiscoveredServices_ConsecutiveFailures]
        CHECK ([ConsecutiveFailures] >= 0),

    CONSTRAINT [CK_DiscoveredServices_ObservationDates]
        CHECK (
            [LastSeenAtUtc] >= [FirstSeenAtUtc]
            AND [LastCheckedAtUtc] >= [LastSeenAtUtc]
        ),

    CONSTRAINT [CK_DiscoveredServices_StatusChange]
        CHECK (
            [LastStatusChangeAtUtc] IS NULL
            OR (
                [LastStatusChangeAtUtc] >= [FirstSeenAtUtc]
                AND [LastStatusChangeAtUtc]
                    <= [LastCheckedAtUtc]
            )
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveredServices_CheckId]
    ON [discovery].[DiscoveredServices]
    (
        [DiscoveryCheckId],
        [DiscoveredHostId]
    )
    INCLUDE ([Status]);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveredServices_HostId_Status]
    ON [discovery].[DiscoveredServices]
    (
        [DiscoveredHostId],
        [Status]
    )
    INCLUDE ([DiscoveryCheckId], [LastSeenAtUtc]);
GO