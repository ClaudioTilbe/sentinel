CREATE TABLE [monitoring].[HostGroups]
(
    [Id] BIGINT IDENTITY(1,1) NOT NULL,
    [Name] NVARCHAR(128) NOT NULL,
    [Description] NVARCHAR(1024) NULL,

    CONSTRAINT [PK_HostGroups]
        PRIMARY KEY CLUSTERED ([Id]),

    CONSTRAINT [UQ_HostGroups_Name]
        UNIQUE ([Name]),

    CONSTRAINT [CK_HostGroups_Name]
        CHECK (LEN(TRIM([Name])) > 0)
);
GO