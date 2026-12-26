CREATE PROCEDURE [topology].[NetworkInterface_Disable]
    @HostId BIGINT,
    @Id BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @IsEnabled BIT;
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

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
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[NetworkInterfaces]

            SET
                [IsEnabled] = 0,

                [UpdatedAtUtc] =
                    CASE
                        WHEN @NowUtc <
                            COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                        ELSE @NowUtc
                    END

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(0 AS BIT) AS [IsEnabled],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO