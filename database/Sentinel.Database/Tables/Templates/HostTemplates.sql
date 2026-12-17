CREATE TABLE [templates].[HostTemplates]
(
    [HostId] BIGINT NOT NULL,
    [TemplateId] BIGINT NOT NULL,
    [AppliedVersion] INT NOT NULL,

    [AppliedAtUtc] DATETIME2(7) NOT NULL
        CONSTRAINT [DF_HostTemplates_AppliedAtUtc]
        DEFAULT (SYSUTCDATETIME()),

    [LastSyncAtUtc] DATETIME2(7) NULL,

    CONSTRAINT [PK_HostTemplates]
        PRIMARY KEY CLUSTERED ([HostId], [TemplateId]),

    CONSTRAINT [FK_HostTemplates_Hosts]
        FOREIGN KEY ([HostId])
        REFERENCES [monitoring].[Hosts] ([Id]),

    CONSTRAINT [FK_HostTemplates_Templates]
        FOREIGN KEY ([TemplateId])
        REFERENCES [templates].[Templates] ([Id]),

    CONSTRAINT [CK_HostTemplates_AppliedVersion]
        CHECK ([AppliedVersion] > 0),

    CONSTRAINT [CK_HostTemplates_LastSyncAtUtc]
        CHECK (
            [LastSyncAtUtc] IS NULL
            OR [LastSyncAtUtc] >= [AppliedAtUtc]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_HostTemplates_TemplateId]
    ON [templates].[HostTemplates]
    (
        [TemplateId],
        [HostId]
    )
    INCLUDE ([AppliedVersion]);
GO