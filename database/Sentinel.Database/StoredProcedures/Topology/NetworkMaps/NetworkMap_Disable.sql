CREATE PROCEDURE [topology].[NetworkMap_Disable]
    @Id BIGINT,
    @ExpectedRowVersion BINARY(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ExpectedRowVersion IS NULL
        THROW 59010, 'Expected network map row version is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @CurrentRowVersion BINARY(8);
    DECLARE @IsEnabled BIT;
    DECLARE @UpdatedAtUtc DATETIME2(7);
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT
            @CurrentRowVersion = [RowVersion],
            @IsEnabled = [IsEnabled],
            @UpdatedAtUtc = [UpdatedAtUtc]

        FROM [topology].[NetworkMaps]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @CurrentRowVersion IS NULL
            THROW 59011, 'Network map does not exist.', 1;

        IF @CurrentRowVersion <> @ExpectedRowVersion
            THROW 59012, 'Network map concurrency conflict.', 1;

        IF @IsEnabled = 1
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [topology].[NetworkMaps]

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

            SELECT
                @CurrentRowVersion = [RowVersion],
                @UpdatedAtUtc = [UpdatedAtUtc]

            FROM [topology].[NetworkMaps]

            WHERE [Id] = @Id;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            CAST(0 AS BIT) AS [IsEnabled],
            @Changed AS [Changed],
            @CurrentRowVersion AS [RowVersion],
            @UpdatedAtUtc AS [UpdatedAtUtc];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO