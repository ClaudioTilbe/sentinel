CREATE PROCEDURE [topology].[MapLink_Create]
    @NetworkMapId BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @SourceNodeId BIGINT,
    @TargetNodeId BIGINT,
    @LinkType INT,
    @SourceNetworkInterfaceId BIGINT = NULL,
    @TargetNetworkInterfaceId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @Label NVARCHAR(256) = NULL,
    @LineStyle INT = 1,
    @LineWidth DECIMAL(6,2) = 2,
    @LineColor NVARCHAR(32) = NULL,
    @ProblemColor NVARCHAR(32) = NULL,
    @CapacityBps BIGINT = NULL,
    @StyleJson NVARCHAR(MAX) = NULL,
    @IsDiscovered BIT = 0,
    @IsVisible BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Label = NULLIF(TRIM(@Label), N'');
    SET @LineColor = NULLIF(TRIM(@LineColor), N'');
    SET @ProblemColor = NULLIF(TRIM(@ProblemColor), N'');

    IF @IsDiscovered IS NULL OR @IsVisible IS NULL
        THROW 59077, 'Map link flags are required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @LinkRowVersion BINARY(8);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent map.
        --------------------------------------------------------

        SELECT @MapRowVersion = [RowVersion]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @NetworkMapId;

        IF @MapRowVersion IS NULL
            THROW 59053, 'Parent network map does not exist.', 1;

        IF @ExpectedMapRowVersion IS NULL
            OR @ExpectedMapRowVersion <> @MapRowVersion
            THROW 59054, 'Parent network map concurrency conflict.', 1;

        --------------------------------------------------------
        -- Validate link configuration.
        --------------------------------------------------------

        EXEC [topology].[MapLink_Validate]
            @NetworkMapId = @NetworkMapId,
            @SourceNodeId = @SourceNodeId,
            @TargetNodeId = @TargetNodeId,
            @LinkType = @LinkType,
            @LineStyle = @LineStyle,
            @LineWidth = @LineWidth,
            @SourceNetworkInterfaceId = @SourceNetworkInterfaceId,
            @TargetNetworkInterfaceId = @TargetNetworkInterfaceId,
            @TriggerId = @TriggerId,
            @CapacityBps = @CapacityBps,
            @StyleJson = @StyleJson;

        --------------------------------------------------------
        -- Create link.
        --------------------------------------------------------

        INSERT INTO [topology].[MapLinks]
        (
            [NetworkMapId],
            [SourceNodeId],
            [TargetNodeId],
            [SourceNetworkInterfaceId],
            [TargetNetworkInterfaceId],
            [TriggerId],
            [Label],
            [LinkType],
            [LineStyle],
            [LineWidth],
            [LineColor],
            [ProblemColor],
            [CapacityBps],
            [StyleJson],
            [IsDiscovered],
            [IsVisible]
        )
        VALUES
        (
            @NetworkMapId,
            @SourceNodeId,
            @TargetNodeId,
            @SourceNetworkInterfaceId,
            @TargetNetworkInterfaceId,
            @TriggerId,
            @Label,
            @LinkType,
            @LineStyle,
            @LineWidth,
            @LineColor,
            @ProblemColor,
            @CapacityBps,
            @StyleJson,
            @IsDiscovered,
            @IsVisible
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        SELECT @LinkRowVersion = [RowVersion]
        FROM [topology].[MapLinks]
        WHERE [Id] = @Id;

        --------------------------------------------------------
        -- Update parent map version.
        --------------------------------------------------------

        EXEC [topology].[NetworkMap_Touch]
            @Id = @NetworkMapId,
            @NewRowVersion = @MapRowVersion OUTPUT;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @LinkRowVersion AS [RowVersion],
            @MapRowVersion AS [MapRowVersion];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO