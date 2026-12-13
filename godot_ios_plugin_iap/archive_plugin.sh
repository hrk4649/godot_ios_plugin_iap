#!/bin/bash

# make zip archive for Asset Store

PLUGIN_NAME=ios-in-app-purchase

XCF_REL=bin/$PLUGIN_NAME.release.xcframework
XCF_DBG=bin/$PLUGIN_NAME.debug.xcframework
GDIP_FILE=$PLUGIN_NAME.gdip
LICENSE_FILE="../LICENSE"

ARCHIVE_DIR="archive"
IOS_DIR="ios"
PLUGIN_DIR=$ARCHIVE_DIR/$IOS_DIR/plugins/$PLUGIN_NAME
PLUGIN_LICENSE=$PLUGIN_DIR/LICENSE
ZIP_FILE=$PLUGIN_NAME.zip

echo PLUGIN_NAME $PLUGIN_NAME
echo XCF_REL $XCF_REL
echo XCF_DBG $XCF_DBG
echo GDIP_FILE $GDIP_FILE
echo ARCHIVE_DIR $ARCHIVE_DIR
echo IOS_DIR $IOS_DIR
echo PLUGIN_DIR $PLUGIN_DIR
echo PLUGIN_LICENSE $PLUGIN_LICENSE

if [ ! -d $XCF_REL ]
then
    echo no $XCF_REL exists. exit.
    exit 1
fi

if [ ! -d $XCF_DBG ]
then
    echo no $XCF_DBG exists. exit.
    exit 1
fi

# stop copying files if ARCHIVE_DIR exists
if [ -d $ARCHIVE_DIR ]
then
    echo Directory \"$ARCHIVE_DIR\" exists. exit.
    exit 1
fi


echo mkdir $PLUGIN_DIR
mkdir -p $PLUGIN_DIR
echo copy $XCF_REL to $PLUGIN_DIR
cp -r $XCF_REL $PLUGIN_DIR
echo copy $XCF_DBG to $PLUGIN_DIR
cp -r $XCF_DBG $PLUGIN_DIR
echo copy $GDIP_FILE to $PLUGIN_DIR
cp $GDIP_FILE $PLUGIN_DIR
echo copy $LICENSE_FILE to $PLUGIN_LICENSE
cp $LICENSE_FILE $PLUGIN_LICENSE
echo make zip file "$ARCHIVE_DIR/$ZIP_FILE"
if ! (cd "$ARCHIVE_DIR" && zip -r "$ZIP_FILE" "$IOS_DIR"); then
    echo "Failed to create archive" >&2
    exit 1
fi
