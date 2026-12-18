CREATE PROCEDURE [monitoring].[HostInterface_SetPrimary]
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @HostId BIGINT;
    DECLARE @InterfaceType INT;
    DECLARE @LockedHostId BIGINT;

    BEGIN TRY

        BEGIN TRANSACTION;

        SELECT
            @HostId = [HostId],
            @InterfaceType = [InterfaceType]
        FROM [monitoring].[HostInterfaces]
        WHERE [Id] = @Id;

        IF @HostId IS NULL
            THROW 51019, 'Host interface not found.', 1;

        SELECT
            @LockedHostId = [Id]
        FROM [monitoring].[Hosts] WITH (UPDLOCK, HOLDLOCK)
        WHERE [Id] = @HostId;

        IF @LockedHostId IS NULL
            THROW 51006, 'Host not found.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[HostInterfaces]
                WITH (UPDLOCK, HOLDLOCK)
            WHERE [Id] = @Id
                AND [HostId] = @HostId
                AND [InterfaceType] = @InterfaceType
        )
            THROW 51019, 'Host interface not found.', 1;

        UPDATE [monitoring].[HostInterfaces]
        SET [IsPrimary] = 0
        WHERE [HostId] = @HostId
            AND [InterfaceType] = @InterfaceType
            AND [IsPrimary] = 1
            AND [Id] <> @Id;

        UPDATE [monitoring].[HostInterfaces]
        SET [IsPrimary] = 1
        WHERE [Id] = @Id
            AND [IsPrimary] = 0;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 51018, 'A primary interface of this type already exists for the host.', 1;

        THROW;

    END CATCH;
END;
GO