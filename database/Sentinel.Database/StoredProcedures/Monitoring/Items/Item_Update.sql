CREATE PROCEDURE [monitoring].[Item_Update]
    @Id BIGINT,
    @Name NVARCHAR(256),
    @HostInterfaceId BIGINT,
    @ParametersJson NVARCHAR(MAX),
    @Unit NVARCHAR(32),
    @IntervalSeconds INT,
    @TimeoutSeconds INT,
    @HistoryRetentionDays INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);
    SET @Unit = NULLIF(TRIM(@Unit), N'');
    SET @ParametersJson = NULLIF(TRIM(@ParametersJson), N'');

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 51032, 'Item name is required.', 1;

    IF @IntervalSeconds IS NULL OR @IntervalSeconds <= 0
        THROW 51036, 'Item interval must be greater than zero.', 1;

    IF @TimeoutSeconds IS NULL OR @TimeoutSeconds <= 0
        THROW 51037, 'Item timeout must be greater than zero.', 1;

    IF @HistoryRetentionDays IS NULL OR @HistoryRetentionDays <= 0
        THROW 51038, 'History retention must be greater than zero.', 1;

    IF @ParametersJson IS NOT NULL
        AND ISJSON(@ParametersJson) <> 1
        THROW 51039, 'Invalid item parameters JSON.', 1;

    DECLARE @HostId BIGINT;
    DECLARE @ItemType INT;
    DECLARE @TemplateId BIGINT;

    SELECT
        @HostId = [HostId],
        @ItemType = [ItemType],
        @TemplateId = [TemplateId]
    FROM [monitoring].[Items]
    WHERE [Id] = @Id;

    IF @HostId IS NULL
        THROW 51045, 'Item not found.', 1;

    IF @TemplateId IS NOT NULL
        THROW 51046, 'Inherited items must be managed through their template.', 1;

    IF @HostInterfaceId IS NULL AND @ItemType <> 3
        THROW 51041, 'A host interface is required for this item type.', 1;

    IF @HostInterfaceId IS NOT NULL
    BEGIN

        DECLARE @InterfaceType INT;

        SELECT
            @InterfaceType = [InterfaceType]
        FROM [monitoring].[HostInterfaces]
        WHERE [Id] = @HostInterfaceId
            AND [HostId] = @HostId;

        IF @InterfaceType IS NULL
            THROW 51042, 'Interface does not belong to the specified host.', 1;

        IF @InterfaceType <> @ItemType
            THROW 51043, 'Item and interface types are incompatible.', 1;

    END;

    UPDATE [monitoring].[Items]
    SET
        [Name] = @Name,
        [HostInterfaceId] = @HostInterfaceId,
        [ParametersJson] = @ParametersJson,
        [Unit] = @Unit,
        [IntervalSeconds] = @IntervalSeconds,
        [TimeoutSeconds] = @TimeoutSeconds,
        [HistoryRetentionDays] = @HistoryRetentionDays
    WHERE [Id] = @Id
        AND [TemplateId] IS NULL;

    IF @@ROWCOUNT = 0
    BEGIN

        IF EXISTS
        (
            SELECT 1
            FROM [monitoring].[Items]
            WHERE [Id] = @Id
                AND [TemplateId] IS NOT NULL
        )
            THROW 51046, 'Inherited items must be managed through their template.', 1;

        THROW 51045, 'Item not found.', 1;

    END;
END;
GO