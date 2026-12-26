CREATE PROCEDURE [topology].[MapLink_Update]
    @NetworkMapId BIGINT,
    @Id BIGINT,
    @ExpectedMapRowVersion BINARY(8),
    @ExpectedRowVersion BINARY(8),
    @LinkType INT,
    @LineStyle INT,
    @LineWidth DECIMAL(6,2),
    @SourceNetworkInterfaceId BIGINT = NULL,
    @TargetNetworkInterfaceId BIGINT = NULL,
    @TriggerId BIGINT = NULL,
    @Label NVARCHAR(256) = NULL,
    @LineColor NVARCHAR(32) = NULL,
    @ProblemColor NVARCHAR(32) = NULL,
    @CapacityBps BIGINT = NULL,
    @StyleJson NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Label = NULLIF(TRIM(@Label), N'');
    SET @LineColor = NULLIF(TRIM(@LineColor), N'');
    SET @ProblemColor = NULLIF(TRIM(@ProblemColor), N'');

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;
    DECLARE @MapRowVersion BINARY(8);
    DECLARE @LinkRowVersion BINARY(8);
    DECLARE @SourceNodeId BIGINT;
    DECLARE @TargetNodeId BIGINT;
    DECLARE @NowUtc DATETIME2(7);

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
        -- Lock target link.
        --------------------------------------------------------

        SELECT
            @LinkRowVersion = [RowVersion],
            @SourceNodeId = [SourceNodeId],
            @TargetNodeId = [TargetNodeId]

        FROM [topology].[MapLinks]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [NetworkMapId] = @NetworkMapId;

        IF @LinkRowVersion IS NULL
            THROW 59078, 'Map link does not exist.', 1;

        IF @ExpectedRowVersion IS NULL
            OR @ExpectedRowVersion <> @LinkRowVersion
            THROW 59079, 'Map link concurrency conflict.', 1;

        --------------------------------------------------------
        -- Validate configuration.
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
        -- Detect meaningful changes.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT
                @SourceNetworkInterfaceId,
                @TargetNetworkInterfaceId,
                @TriggerId,
                @LinkType,
                @LineStyle,
                @LineWidth,
                @CapacityBps,
                CONVERT(VARBINARY(MAX), @Label),
                CONVERT(VARBINARY(MAX), @LineColor),
                CONVERT(VARBINARY(MAX), @ProblemColor),
                CONVERT(VARBINARY(MAX), @StyleJson)

            EXCEPT

            SELECT
                [SourceNetworkInterfaceId],
                [TargetNetworkInterfaceId],
                [TriggerId],
                [LinkType],
                [LineStyle],
                [LineWidth],
                [CapacityBps],
                CONVERT(VARBINARY(MAX), [Label]),
                CONVERT(VARBINARY(MAX), [LineColor]),
                CONVERT(VARBINARY(MAX), [ProblemColor]),
                CONVERT(VARBINARY(MAX), [StyleJson])

            FROM [topology].[MapLinks]
            WHERE [Id] = @Id
        )
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[MapLinks]

            SET
                [SourceNetworkInterfaceId] = @SourceNetworkInterfaceId,
                [TargetNetworkInterfaceId] = @TargetNetworkInterfaceId,
                [TriggerId] = @TriggerId,
                [Label] = @Label,
                [LinkType] = @LinkType,
                [LineStyle] = @LineStyle,
                [LineWidth] = @LineWidth,
                [LineColor] = @LineColor,
                [ProblemColor] = @ProblemColor,
                [CapacityBps] = @CapacityBps,
                [StyleJson] = @StyleJson,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SELECT @LinkRowVersion = [RowVersion]
            FROM [topology].[MapLinks]
            WHERE [Id] = @Id;

            EXEC [topology].[NetworkMap_Touch]
                @Id = @NetworkMapId,
                @NewRowVersion = @MapRowVersion OUTPUT;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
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