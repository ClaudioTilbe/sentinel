CREATE TABLE [templates].[TemplateTriggerItems]
(
    [TemplateId] BIGINT NOT NULL,
    [TemplateTriggerId] BIGINT NOT NULL,
    [TemplateItemId] BIGINT NOT NULL,

    CONSTRAINT [PK_TemplateTriggerItems]
        PRIMARY KEY CLUSTERED
        (
            [TemplateTriggerId],
            [TemplateItemId]
        ),

    CONSTRAINT [FK_TemplateTriggerItems_TemplateTriggers]
        FOREIGN KEY ([TemplateId], [TemplateTriggerId])
        REFERENCES [templates].[TemplateTriggers]
        (
            [TemplateId],
            [Id]
        ),

    CONSTRAINT [FK_TemplateTriggerItems_TemplateItems]
        FOREIGN KEY ([TemplateId], [TemplateItemId])
        REFERENCES [templates].[TemplateItems]
        (
            [TemplateId],
            [Id]
        )
);
GO

CREATE NONCLUSTERED INDEX [IX_TemplateTriggerItems_TemplateItemId]
    ON [templates].[TemplateTriggerItems]
    (
        [TemplateItemId],
        [TemplateTriggerId]
    )
    INCLUDE ([TemplateId]);
GO