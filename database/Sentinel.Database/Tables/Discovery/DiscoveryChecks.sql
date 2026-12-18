CREATE TABLE [discovery].[DiscoveryChecks]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [DiscoveryRuleId] BIGINT NOT NULL,
    [CredentialId] BIGINT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [CheckType] INT NOT NULL,
    [Port] INT NULL,
    [ParametersJson] NVARCHAR(MAX) NULL,

    [TimeoutSeconds] INT NOT NULL
        CONSTRAINT [DF_DiscoveryChecks_TimeoutSeconds]
        DEFAULT (5),

    [IsEnabled] BIT NOT NULL
        CONSTRAINT [DF_DiscoveryChecks_IsEnabled]
        DEFAULT (1),

    CONSTRAINT [PK_DiscoveryChecks]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [FK_DiscoveryChecks_DiscoveryRules]
        FOREIGN KEY ([DiscoveryRuleId])
        REFERENCES [discovery].[DiscoveryRules] ([Id]),

    CONSTRAINT [FK_DiscoveryChecks_Credentials]
        FOREIGN KEY ([CredentialId])
        REFERENCES [security].[Credentials] ([Id]),

    CONSTRAINT [UQ_DiscoveryChecks_RuleId_Name]
        UNIQUE ([DiscoveryRuleId], [Name]),

    CONSTRAINT [UQ_DiscoveryChecks_RuleId_Id]
        UNIQUE ([DiscoveryRuleId], [Id]),

    CONSTRAINT [CK_DiscoveryChecks_Name]
        CHECK (LEN(TRIM([Name])) > 0),

    CONSTRAINT [CK_DiscoveryChecks_CheckType]
        CHECK ([CheckType] IN (1, 2, 3, 4, 5)),

    CONSTRAINT [CK_DiscoveryChecks_Port]
        CHECK (
            [Port] IS NULL
            OR [Port] BETWEEN 1 AND 65535
        ),

    CONSTRAINT [CK_DiscoveryChecks_PortRequired]
        CHECK (
            (
                [CheckType] = 1
                AND [Port] IS NULL
            )
            OR
            (
                [CheckType] IN (2, 3, 4, 5)
                AND [Port] IS NOT NULL
            )
        ),

    CONSTRAINT [CK_DiscoveryChecks_IcmpCredential]
        CHECK (
            [CheckType] <> 1
            OR [CredentialId] IS NULL
        ),

    CONSTRAINT [CK_DiscoveryChecks_TimeoutSeconds]
        CHECK ([TimeoutSeconds] > 0),

    CONSTRAINT [CK_DiscoveryChecks_ParametersJson]
        CHECK (
            [ParametersJson] IS NULL
            OR ISJSON([ParametersJson]) = 1
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveryChecks_Enabled]
    ON [discovery].[DiscoveryChecks]
    (
        [DiscoveryRuleId],
        [Id]
    )
    WHERE [IsEnabled] = 1;
GO

CREATE NONCLUSTERED INDEX [IX_DiscoveryChecks_CredentialId]
    ON [discovery].[DiscoveryChecks] ([CredentialId])
    WHERE [CredentialId] IS NOT NULL;
GO