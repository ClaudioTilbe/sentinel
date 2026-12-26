CREATE PROCEDURE [topology].[NetworkInterface_Delete]
    @HostId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @IsEnabled BIT;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Lock parent host.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts] WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 59027, 'Network interface host does not exist.', 1;

        SELECT @IsEnabled = [IsEnabled]

        FROM [topology].[NetworkInterfaces]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [HostId] = @HostId;

        IF @IsEnabled IS NULL
            THROW 59032, 'Network interface does not exist.', 1;

        IF @IsEnabled = 1
            THROW 59038, 'Network interface must be disabled before deletion.', 1;

        --------------------------------------------------------
        -- Validate outgoing map links.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[MapLinks]

            WHERE [SourceNetworkInterfaceId] = @Id
        )
            THROW 59039, 'Network interface is referenced by a map link.', 1;

        --------------------------------------------------------
        -- Validate incoming map links.
        --------------------------------------------------------

        IF EXISTS
        (
            SELECT 1

            FROM [topology].[MapLinks]

            WHERE [TargetNetworkInterfaceId] = @Id
        )
            THROW 59039, 'Network interface is referenced by a map link.', 1;

        --------------------------------------------------------
        -- Delete interface.
        --------------------------------------------------------

        DELETE FROM [topology].[NetworkInterfaces]

        WHERE
            [Id] = @Id
            AND [HostId] = @HostId;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(1 AS BIT) AS [Deleted];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() = 547
            THROW 59040, 'Network interface has dependent records.', 1;

        THROW;

    END CATCH;
END;
GO