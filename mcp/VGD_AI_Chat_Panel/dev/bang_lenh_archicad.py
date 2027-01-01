"""Làm bảng lệnh Archicad gọn cho bot từ tài liệu của Tapir (MIT): python dev/bang_lenh_archicad.py <tapir-archicad-automation/docs>
Ghi ra app/design/archicad_lenh.json. Chỉ những lệnh kể ở đây mới tới tay bot; thêm lệnh thì xem trước nó có ghi, đọc file, mở hộp thoại hay tắt Archicad không.
"""
import json
from pathlib import Path
import re
import sys

LOOK = '''GetProjectInfo GetProjectInfoFields GetStories GetHotlinks GetSelectedElements GetElementsByType GetAllElements GetModelSummary GetPropertyValueSummary GetElementTable GetElementTypeNames GetElementsByCriteria GetDetailsOfElements
Get3DBoundingBoxes Get2DBoundingBoxes GetQuantitiesOfElements GetSubelementsOfHierarchicalElements GetConnectedElements GetZoneBoundaries GetCollisions GetGDLParametersOfElements GetGroupsOfElements GetLinksOfElements GetElementAtCoordinate
GetFavoritesByType GetAllFavorites SearchFavorites GetFavoriteDetails SearchProperties GetAllProperties GetPropertyValuesOfElements GetTypedPropertyValuesOfElements
GetClassificationsOfElements GetElementsByClassification GetAllClassificationSystems GetAttributesByType GetLayers GetLayerCombinations GetBuildingMaterials GetComposites GetProfiles GetSurfaces GetFills GetLines GetFontsByName
GetLibraries FindLibraryParts SearchLibraryParts GetAvailableLibraryParts GetGDLParametersOfLibraryParts GetMissingLibPartNames GetUnusedAttributes
GetPublisherSets GetDatabases GetNavigatorItemTree GetLayoutSettings GetViewSettings GetModelViewOptions GetSchedules GetSectionsAndElevationsDetails GetCurrentWindowType GetCameras Get3DCutPlanes GetGridElements GetElementTrims GetSolidElementLinks
GetDimensionData GetIssues GetCommentsFromIssue GetElementsAttachedToIssue GetDesignOptions GetElementsOfDesignOptions GetRenovationStatusOfElements GetTeamworkStatus GetReservationStatusOfElements CheckLibraries GetElementFieldDefinitions GetElementFields
ChangeSelectionOfElements DeselectAll HighlightElements ChangeWindow FitInWindow ZoomToElements ShowElementsIn3D'''.split()
EDIT = '''SetProjectInfoField InsertStory ModifyStory SetDetailsOfElements SetElementFields MoveElements AlignElements DistributeElements ElevateElements RotateElements MirrorElements CopyElements RotateCopyElements ScaleElements DeleteElements
LockElements UnlockElements SetGDLParametersOfElements ChangeLibraryPartOfElements CreateColumns CreateWalls CreateBeams CreateStairs CreateSlabs CreateWindows CreateDoors CreateOpenings CreateMorphs CreateRoofs CreateShells CreateSkylights CreateRailings CreateRailingsFromPolyline CreateCurtainWalls
CreateAssociativeDimensions CreateAssociativeDimensionsOnSection CreateWallThicknessDimensions CreateZones CreatePolylines CreateLineElements CreateArcs CreateCircles CreateHotspots CreateHatches CreateSplines CreateObjects CreateLamps CreateGridElements CreateMeshes CreateLabels CreateTexts CreateLevelDimensions CreateAngleDimensions CreateRadialDimensions
ModifyWalls ModifyBeams ModifySlabs ModifyColumns ModifyWindows ModifyDoors ModifyOpenings ModifyMorphs ModifyRoofs ModifyMeshes ModifyObjects ModifyLamps ModifyTexts ModifyLabels ModifyStairs ModifyZones ModifyPolylines ModifyHatches ModifyCurtainWalls ChangeTextContent UpdateZones SetZoneLabelingSettings
CreateGroups UngroupElements LinkElements ApplyFavoritesToElementDefaults ApplyFavoritesToElements CreateFavoritesFromElements SetPropertyValuesOfElements CreatePropertyGroups CreatePropertyDefinitions SetClassificationsOfElements
CreateLayers CreateLayerCombinations ModifyLayers ActivateLayerCombination CreateBuildingMaterials CreateComposites CreateSurfaces CreateLines CreateFills RenameAttributes CreateIssue AddCommentToIssue AttachElementsToIssue
UpdateDrawings CreateLayout CreateLayoutSubset CreateDrawings CreateViewsInViewMap CreateViewMapFolder CloneProjectMapItemToViewMap RenameNavigatorItem SetViewSettings CreateSections CreateElevations CreateInteriorElevations CreateDetails CreateWorksheets CreateCameras ModifyCameras SetLayoutSettings
SetCurrent3DStyle Set3DCutPlanes TrimElements CreateSolidElementLinks CreateSolidOperations MergeElements MoveElementsToDesignOptions SetRenovationStatusOfElements ReserveElements ReleaseElements'''.split()
MOST = 2600
SHARED = {}


def short(text, most):
    text = re.sub(r'\s+', ' ', text or '').strip()
    return text if len(text) <= most else text[:most].rsplit(' ', 1)[0] + '…'


def shape(one, depth, words):
    """Kiểu dữ liệu viết gọn: * là bắt buộc, chữ sau dấu gạch đứng là các giá trị nhận được."""
    if not isinstance(one, dict):
        return 'any'
    if '$ref' in one:
        one = {**SHARED.get(one['$ref'].split('/')[-1], {}), **{key: value for key, value in one.items() if key == 'description'}}
        # Mã phần tử lặp khắp nơi, viết một chữ cho gọn
        if set(one.get('properties', {})) == {'guid'}:
            return '{guid*: chữ}'
    for key in ('oneOf', 'anyOf'):
        if key in one:
            parts = [shape(part, depth, words) for part in one[key]]
            return ' hoặc '.join(dict.fromkeys([part for part in parts if part != 'any'] or parts))
    if 'enum' in one:
        return '|'.join(map(str, one['enum'][:40]))
    kind = one.get('type')
    if kind == 'array':
        return f"[{shape(one.get('items', {}), depth, words)}]"
    if 'properties' in one:
        if depth <= 0:
            return '{…}'
        needed = set(one.get('required', []))
        fields = []
        for name, part in one['properties'].items():
            about = f" ({short(part.get('description'), words)})" if words and isinstance(part, dict) and part.get('description') else ''
            fields.append(f"{name}{'*' if name in needed else ''}: {shape(part, depth - 1, words)}{about}")
        return '{' + ', '.join(fields) + '}'
    return {'integer': 'int', 'number': 'số', 'string': 'chữ', 'boolean': 'true|false', 'object': '{}'}.get(kind, 'any')


def told(schema):
    """Mô tả dài thì bớt dần chữ chú thích, rồi bớt tầng."""
    while schema and '$ref' in schema:
        schema = SHARED[schema['$ref'].split('/')[-1]]
    if not schema or not any(key in schema for key in ('properties', 'oneOf', 'anyOf')):
        return ''
    for depth, words in ((7, 110), (7, 60), (6, 30), (6, 0), (4, 0), (3, 0), (2, 0)):
        text = shape(schema, depth, words)
        if len(text) <= MOST:
            return text
    return text[:MOST] + '…'


def main():
    docs = Path(sys.argv[1])
    commands, seen = {}, {}
    for path in sorted((docs / 'commands').glob('*.json')):
        for one in json.loads(path.read_text(encoding='utf-8')).get('commands', []):
            if 'inputSchema' in one:
                seen[one['name']] = one
        SHARED.update(json.loads(path.read_text(encoding='utf-8')).get('schemaDefinitions', {}))
    missing = [name for name in LOOK + EDIT if name not in seen]
    if missing:
        sys.exit(f'Tapir không còn lệnh: {missing}')
    for name in LOOK + EDIT:
        one = seen[name]
        commands[name] = {'moi': one['version'], 'mo_ta': short(one['description'], 220), 'vao': told(one.get('inputSchema'))}
        if name in EDIT:
            commands[name]['sua'] = True
        if name in SHARED['BatchCommandName']['enum']:
            commands[name]['gop'] = True
    target = Path(__file__).resolve().parent.parent / 'app/design/archicad_lenh.json'
    lines = ',\n'.join(f'{json.dumps(name)}: {json.dumps(one, ensure_ascii=False)}' for name, one in commands.items())
    target.write_text('{\n' + lines + '\n}\n', encoding='utf-8', newline='\n')
    print(len(commands), 'lệnh,', target.stat().st_size, 'byte')


main()
