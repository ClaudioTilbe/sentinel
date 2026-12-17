CREATE TABLE [monitoring].[TriggerItems]
(
    [TriggerId] BIGINT NOT NULL,
    [ItemId] BIGINT NOT NULL,

    CONSTRAINT [PK_TriggerItems]
        PRIMARY KEY CLUSTERED ([TriggerId], [ItemId]),

    CONSTRAINT [FK_TriggerItems_Triggers]
        FOREIGN KEY ([TriggerId])
        REFERENCES [monitoring].[Triggers] ([Id]),

    CONSTRAINT [FK_TriggerItems_Items]
        FOREIGN KEY ([ItemId])
        REFERENCES [monitoring].[Items] ([Id])
);
GO

CREATE NONCLUSTERED INDEX [IX_TriggerItems_ItemId]
    ON [monitoring].[TriggerItems] ([ItemId], [TriggerId]);
GO