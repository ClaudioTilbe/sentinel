CREATE PROCEDURE [monitoring].[Item_Create]
    @HostId BIGINT,
    @Name NVARCHAR(256),
    @Key NVARCHAR(256),
    @ItemType INT,
    @ValueType INT,
    @HostInterfaceId BIGINT = NULL,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @Unit NVARCHAR(32) = NULL,
    @IntervalSeconds INT = 60,
    @TimeoutSeconds INT = 5,
    @HistoryRetentionDays INT = 30,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = TRIM(@Name);
    SET @Key = TRIM(@Key);
    SET @Unit = NULLIF(TRIM(@Unit), N'');
    SET @ParametersJson = NULLIF(TRIM(@ParametersJson), N'');

    IF @Name IS NULL OR LEN(@Name) = 0
        THROW 51032, 'Item name is required.', 1;

    IF @Key IS NULL OR LEN(@Key) = 0
        THROW 51033, 'Item key is required.', 1;

    IF @ItemType IS NULL
        OR @ItemType NOT IN (1, 2, 3, 4, 5)
        THROW 51034, 'Invalid item type.', 1;

    IF @ValueType IS NULL
        OR @ValueType NOT IN (1, 2, 3, 4)
        THROW 51035, 'Invalid item value type.', 1;

    IF @IntervalSeconds IS NULL OR @IntervalSeconds <= 0
        THROW 51036, 'Item interval must be greater than zero.', 1;

    IF @TimeoutSeconds IS NULL OR @TimeoutSeconds <= 0
        THROW 51037, 'Item timeout must be greater than zero.', 1;

    IF @HistoryRetentionDays IS NULL OR @HistoryRetentionDays <= 0
        THROW 51038, 'History retention must be greater than zero.', 1;

    IF @ParametersJson IS NOT NULL
        AND ISJSON(@ParametersJson) <> 1
        THROW 51039, 'Invalid item parameters JSON.', 1;

    IF @IsEnabled IS NULL
        THROW 51040, 'Item enabled status is required.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM [monitoring].[Hosts]
        WHERE [Id] = @HostId
    )
        THROW 51006, 'Host not found.', 1;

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

    BEGIN TRY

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
        OUTPUT INSERTED.[Id]
        VALUES
        (
            @HostId,
            @HostInterfaceId,
            NULL,
            NULL,
            @Name,
            @Key,
            @ItemType,
            @ValueType,
            @ParametersJson,
            @Unit,
            @IntervalSeconds,
            @TimeoutSeconds,
            @HistoryRetentionDays,
            @IsEnabled
        );

    END TRY
    BEGIN CATCH

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51044, 'An item with this key already exists for the host.', 1;

        THROW;

    END CATCH;
END;
GO