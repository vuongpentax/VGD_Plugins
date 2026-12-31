# encoding: UTF-8

module VGD
  module AiChat
    # Lệnh của plugin khác mà bot gọi được từ Ruby. Megasu có một cửa chung (Megasu::Commands.run), nên biết được bot định chạy lệnh nào.
    # Lệnh trong SAFE chỉ vẽ, chọn, đổi góc nhìn hay mở bảng, hoàn tác được. Lệnh khác (lưu, trả về bản cũ, nhập, xuất, chia sẻ,
    # đổi cài đặt, lệnh mới chưa biết) thì phải hỏi người dùng ở mọi cấp. Thêm lệnh vào đây chỉ khi chắc nó không đụng tới file hay cài đặt.
    module PluginCommands
      PLACES = %w[Megasu::Commands Megasu::ApiCommands].freeze
      SAFE = %w[
        sk_model_info analytics statistics
        sk_cut cut_with_base_point sk_copy copy_with_base_point paste sk_paste_in_place paste_as_group paste_as_component isolate ghost_objects invert_visibility sk_hide
        hide_overlap hide_edges_deep hide_faces_deep sk_unhide sk_unhide_all unhide_deep sk_lock lock_all lock_deep sk_unlock sk_unlock_all unlock_deep freeze_selection
        freeze_all freeze_deep unfreeze unfreeze_all active_tag isolate_tag tag tag_deep untag untag_deep import_from_clipboard saved_axes sk_move_axes reset_axes
        previous_axes next_axes
        split_view floating_viewport sk_scene_tabs view_cube dimensions hidden_tags sections model_axes group_axes text_labels sk_hide_rest sk_hide_other_instances
        hide_fade sk_section_plane section_box section_pair edit_section align_section sk_shadows sk_fog edit_sun edit_fog color_by_slope color_by_height attractor_color
        first_person_view sk_walk walk_along_path sk_look_around look_at_axis look_at_face look_at_edge sk_field_of_view roll_view level_view sk_place_camera
        place_on_plan zoom_selected enter_room add_camera create_camera create_from_scene camera_manager update_camera update_from_scene convert_to_scene show_frame
        frame_ratio show_grid rule_of_thirds golden_ratio show_sub_grid diagonals center sk_create_scene sk_update_scene scene_manager sk_zoom_to_photo
        brush nested random alternate grow shrink edge_loop edge_ring edge_chain get_border get_inner get_faces coplanar_faces parallel_faces opposite_faces
        select_horizontal_edges select_vertical_edges select_sloped_edges select_horizontal_faces select_vertical_faces select_sloped_faces selection_sets
        previous_selection next_selection sk_invert_selection sk_select_none keep_only_edges keep_only_soft_edges keep_only_smooth_edges keep_only_curves
        keep_only_polygons keep_only_faces keep_only_soft_faces keep_only_smooth_faces keep_only_guides keep_only_guide_lines keep_only_guide_points keep_only_containers
        keep_only_groups keep_only_components keep_only_dimensions keep_only_linear_dimensions keep_only_radial_dimensions keep_only_text_labels keep_only_single_text
        keep_only_leader_text keep_only_images keep_only_section_planes keep_only_hidden same_material select_by_length same_shape same_name same_size select_by_area
        sk_line normal_line surfaces_line sk_freehand smooth_freehand surfaces_freehand multiline offset_line polyline surfaces_polyline sk_circle circle_3_point ellipse
        sk_pie surfaces_circle surfaces_ellipse surfaces_pie sk_rectangle sk_rotated_rectangle rounded_rectangle surfaces_rectangle sk_polygon polygon_by_side
        polygon_on_3_points polygon_on_plane surfaces_polygon spinner woven_star sk_arc sk_arc_2_point sk_arc_3_point catenary surfaces_arc helix helix_on_path bezier
        convert_to_bezier modify_curve surfaces_modify patch loft loft_along_path sweep_rails rail_revolve inflate tufted_inflate multi_inflate hedra_star teapot shader
        cube cube_3_point diagonal_cube hedra_cube_octa cylinder tube capsule tank spindle polygon_prism triangular_prism sphere dome hedra_dodec_icos torus torus_knot
        cone pyramid hedra_tetra hedra_rhombic pipe pipe_along_path panels frames bars_from_edges
        move move_to_origin nudge arrange distribute exploded_view place_on_face place_by_brush gravity geometry_gravity mate_faces lattice_deform spline_lattice
        attractor_transform attractor_rotate attractor_scale attractor_move random_transform random_rotate random_scale random_move align align_by_points mirror
        mirror_3_points rotate reset_rotation scale reset_scale stretch taper twist shear bend_to_arc bend_on_path bend_to_surface repeat_step copy_multiple scatter
        grid_array polar_array path_array copy_relative copy_to_instances pattern_tile pattern_guides stamp_profile pick_stamp_profile stamp_shape stamp_array edit_stamp
        replace_stamp replace_all_stamps profile pick_profile sweep_profile profile_along_path revolve edit_profile edit_path replace_profile replace_all_profiles
        edit_vertices merge_vertices round_coordinates delete_vertex offset offset_single_edge offset_loop surfaces_offset fillet_corner chamfer_corner extend_and_trim
        connect_edges insert_loop purge_edges purge_stray purge_coplanar purge_triangle doodle_edges revert_doodle square_to_axes straighten_edges weld_edges weld_to_arcs
        rebuild_curves simplify_curves smooth_curves push_pull vector_push_pull round_push_pull follow_push_pull thicken random_push_pull roughen_faces extrude_to_face
        step_push_pull divide_grid quick_split split_by_uv split_by_material triangulate make_faces create_boundary_face flip_faces_out flip_back_faces purge_faces
        delete_inner_faces delete_open_faces delete_stray_faces delete_all_faces smooth smooth_quads soften_coplanar harden_borders project flatten reduce_model
        subdivide_mesh symmetry check_solid relax_mesh smooth_mesh joint split_into_bars slice slice_evenly sculpt_mesh round_edges unroll_faces union subtract intersect
        trim split_solids outer_shell
        sk_make_group group_from_edges group_from_faces group_from_cluster group_from_component group_from_nested explode explode_inside explode_deep make_unique
        make_unique_deep sk_make_component component_from_points component_from_edges component_from_faces component_from_group component_from_similar replace_component
        replace_all_instances clean purge_containers bake_transform move_to_group move_out copy_out merge_groups move_to_root detach_to_group set_axes auto_axes
        set_origin middle_center_origin bottom_center_origin current_model_origin reset_all copy_axes paste_axes reset_component_axes copy_origin paste_origin
        reset_origin sk_interact sk_component_options sk_component_attributes explode_dynamic_components create_bounding_box create_bounding_edges proxy show_all_proxies
        restore_all_proxies face_camera scale_handles simple_handles
        create_material create_material_from_clipboard replace_material isolate_material purge_material remove_material merge sk_paint_bucket paint_deep bake_paint
        unbake_paint unpaint unpaint_deep unpaint_faces unpaint_groups unpaint_back_faces reverse_faces fix_reversed_faces random_paint random_shade edit_texture
        checker_map adjust_texture fit_texture reset_uv shuffle_texture shuffle_texture_u shuffle_texture_v rotate_texture rotate_texture_45 rotate_texture_n45
        rotate_texture_90 rotate_texture_n90 align_texture align_texture_along_width align_texture_along_height object_mapping box_mapping cylinder_mapping sphere_mapping
        planar_mapping surface_mapping quad_mapping path_mapping
        wall walls_from_edges door door_from_face window window_from_face glazing_from_faces opening opening_from_face recut_opening open_leaf close_leaves place_in_wall
        move_opening delete_opening roof roof_frame ceiling floor stair stair_from_faces ramp column column_from_grid beam beam_along_path beam_from_grid footing
        strip_footing assembly pick_assembly build_assembly assembly_along_path edit_assembly replace_assembly replace_all_assemblies finish pick_finish build_finish
        build_finish_from_points edit_finish replace_finish replace_all_finishes
        guide_2_point intersection_point vertex_points origin_point offset_point divide_with_points edges_to_guides guides_to_edges face_normal_guide box_center_point
        arc_center_point face_center_point quick_measure measure_length live_measure sk_protractor angle_3_point area_by_points automatic_dimension overall_dimension
        measure_clearance continuous_dimension baseline_dimension angular_dimension orient_dimensions distribute_dimensions sk_text_3d stroke_text sk_leader_text
        match_text readable_text delete_guide sk_delete_all_guides delete_dimension delete_all_dimensions delete_text delete_all_text
        trim_boundary along_longest_edges camera_mapping cross_point face_cross_line delete_annotations delete_guides delete_dimensions
      ].freeze

      # Lệnh mở bảng đứng chờ người bấm: bot gọi thì SketchUp treo, các lệnh sau cũng không chạy
      HANGS = %w[quick_purge].freeze
      STUCK = 'Không chạy quick_purge từ khung chat: lệnh này làm SketchUp đứng chờ. Dọn bằng run_ruby (purge_unused của definitions, materials, layers), hoặc nhờ người dùng bấm tay.'.freeze

      # Lệnh thay model đang mở bằng model khác hoặc bằng bản đã lưu
      LEAVES = %w[sk_new sk_new_from_template new_from_current sk_open sk_recent_file sk_open_online sk_revert].freeze

      # Mã lệnh viết thẳng thì biết trước khi chạy. Mã tính ra lúc chạy thì guard.rb soi đúng lúc lệnh được gọi
      RUN = /\b(?:Api)?Commands\s*(?:&?\.|::)\s*run\b\s*\(?\s*(?:(?::["']?|["'])((?>\w+))(?!["']?\s*[+%*.\[]))?/.freeze
      # Chạy thẳng khối lệnh lấy từ bảng lệnh, không qua run
      FROM_TABLE = /\bENTRIES\b.*(?:\.\s*(?:call|yield)\b|\.\s*\(|\]\s*\[\s*\]|[(,]\s*&\s*[^:\s])/m.freeze

      def self.safe?(name)
        SAFE.include?(name.to_s)
      end

      # Đoạn code chắc chắn chạy một lệnh không nằm trong SAFE, hoặc chạy mà không biết được là lệnh nào
      def self.asks?(code)
        return true if code =~ FROM_TABLE

        code.scan(RUN).flatten.any? { |name| name ? !safe?(name) : places.any?(&:frozen?) }
      end

      def self.leaves_model?(code)
        code.scan(RUN).flatten.any? { |name| LEAVES.include?(name) }
      end

      # Những chỗ nhận lệnh của Megasu, rỗng khi máy không cài
      def self.places
        PLACES.map { |path| path.split('::').reduce(Object) { |outer, name| outer.is_a?(Module) && outer.const_defined?(name, false) ? outer.const_get(name, false) : nil } }
              .select { |place| place.respond_to?(:run) }
      end

      def self.loaded?
        Object.const_defined?(:Megasu, false)
      end
    end
  end
end
