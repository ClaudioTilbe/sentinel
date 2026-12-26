CREATE PROCEDURE [topology].[NetworkMap_Touch]
    @Id BIGINT,
    @NewRowVersion BINARY(8) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @NewRowVersion = NULL;

    IF XACT_STATE() <> 1
        THROW 59014, 'Network map touch requires an active transaction.', 1;

    DECLARE @NowUtc DATETIME2(7) = SYSUTCDATETIME();

    DECLARE @Updated TABLE
    (
        [RowVersion] BINARY(8)
    );

    UPDATE [topology].[NetworkMaps]

    SET
        [UpdatedAtUtc] =
            CASE
                WHEN @NowUtc <
                    COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                THEN COALESCE([UpdatedAtUtc], [CreatedAtUtc])
                ELSE @NowUtc
            END

    OUTPUT
        INSERTED.[RowVersion]

    INTO @Updated

    WHERE [Id] = @Id;

    IF @@ROWCOUNT = 0
        THROW 59011, 'Network map does not exist.', 1;

    SELECT
        @NewRowVersion = [RowVersion]

    FROM @Updated;
END;
GO